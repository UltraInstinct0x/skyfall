import AVFoundation
import Foundation
import SkyfallCore
import SkyfallSession
import SkyfallVoice

// ---------------------------------------------------------------------------
// Vox — VoxCPM2 on the Neural Engine as a reply voice
//
// The model runs in a small server of its own (scripts/vox), which stays
// loaded between replies and leaves after a quarter of an hour without one.
// Skyfall starts it when the voice first speaks and plays the sound piece by
// piece as it is made: the first piece comes after about half a second.
//
// It is on the Neural Engine, so a busy graphics processor does not make it
// stutter.
// ---------------------------------------------------------------------------

enum VoxServer {
    static var directory: URL { SkyfallCore.modelRoot().deletingLastPathComponent().appendingPathComponent("vox") }
    static var python: URL { directory.appendingPathComponent("venv/bin/python") }
    static var script: URL { directory.appendingPathComponent("vox_server.py") }
    static var socketPath: String { directory.appendingPathComponent("vox.sock").path }

    /// `scripts/vox/install.sh` has been run.
    static var isInstalled: Bool {
        FileManager.default.isExecutableFile(atPath: python.path)
            && FileManager.default.fileExists(atPath: script.path)
    }

    /// A connection to the server, which is started when it is not there.
    /// Loading the model takes a few seconds, and minutes the very first time.
    static func connect(patience: TimeInterval = 240) throws -> Int32 {
        if let descriptor = open() { return descriptor }
        try launch()
        let deadline = Date().addingTimeInterval(patience)
        while Date() < deadline {
            if Task.isCancelled { throw CancellationError() }
            if let descriptor = open() { return descriptor }
            Thread.sleep(forTimeInterval: 0.25)
        }
        throw SkyfallVoiceError("Vox did not start")
    }

    /// Starts the server ahead of the first reply: loading takes seconds.
    static func warm() {
        guard isInstalled else { return }
        Thread.detachNewThread {
            if let descriptor = try? connect() { close(descriptor) }
        }
    }

    private static func open() -> Int32? {
        let descriptor = socket(AF_UNIX, SOCK_STREAM, 0)
        guard descriptor >= 0 else { return nil }
        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        let path = socketPath
        let capacity = MemoryLayout.size(ofValue: address.sun_path)
        guard path.utf8.count < capacity else {
            close(descriptor)
            return nil
        }
        withUnsafeMutableBytes(of: &address.sun_path) { buffer in
            buffer.copyBytes(from: path.utf8)
        }
        let connected = withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.connect(descriptor, $0, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        guard connected == 0 else {
            close(descriptor)
            return nil
        }
        // A reply cut off must not end Skyfall.
        var on: Int32 = 1
        setsockopt(descriptor, SOL_SOCKET, SO_NOSIGPIPE, &on, socklen_t(MemoryLayout<Int32>.size))
        return descriptor
    }

    private static func launch() throws {
        let process = Process()
        process.executableURL = python
        var arguments = [script.path, "--socket", socketPath]
        let voice = directory.appendingPathComponent("voice.wav")
        if FileManager.default.fileExists(atPath: voice.path) { arguments += ["--voice", voice.path] }
        process.arguments = arguments
        let log = directory.appendingPathComponent("server.log")
        FileManager.default.createFile(atPath: log.path, contents: nil)
        let output = try FileHandle(forWritingTo: log)
        process.standardOutput = output
        process.standardError = output
        process.standardInput = FileHandle.nullDevice
        // It speaks to the person: it comes before work in the background.
        process.qualityOfService = .userInteractive
        try process.run()
    }
}

/// What a connection to the server delivers, read on a thread of its own.
private final class VoxStream: @unchecked Sendable {
    private let lock = NSLock()
    private var descriptor: Int32 = -1
    private var cancelled = false

    func cancel() {
        lock.lock()
        cancelled = true
        // Hanging up is what stops the server making more.
        if descriptor >= 0 { shutdown(descriptor, SHUT_RDWR) }
        lock.unlock()
    }

    private func adopt(_ descriptor: Int32) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard !cancelled else { return false }
        self.descriptor = descriptor
        return true
    }

    private func release() {
        lock.lock()
        let descriptor = descriptor
        self.descriptor = -1
        lock.unlock()
        if descriptor >= 0 { close(descriptor) }
    }

    private func read(_ count: Int, from descriptor: Int32) throws -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: count)
        var filled = 0
        while filled < count {
            let got = bytes.withUnsafeMutableBytes { recv(descriptor, $0.baseAddress! + filled, count - filled, 0) }
            guard got > 0 else { throw SkyfallVoiceError("Vox stopped answering") }
            filled += got
        }
        return bytes
    }

    private func number(from descriptor: Int32) throws -> Int {
        let bytes = try read(4, from: descriptor)
        return Int(UInt32(bytes[0]) | UInt32(bytes[1]) << 8 | UInt32(bytes[2]) << 16 | UInt32(bytes[3]) << 24)
    }

    /// Blocks until the reply is complete; `piece` gets the sound as it comes.
    func run(text: String, piece: (_ samples: [Float], _ rate: Int32) -> Void) throws {
        let connection = try VoxServer.connect()
        guard adopt(connection) else {
            close(connection)
            throw CancellationError()
        }
        defer { release() }
        var request = try JSONSerialization.data(withJSONObject: ["text": text])
        request.append(0x0A)
        let sent = request.withUnsafeBytes { send(connection, $0.baseAddress, $0.count, 0) }
        guard sent == request.count else { throw SkyfallVoiceError("Vox did not take the request") }
        let rate = Int32(try number(from: connection))
        while true {
            let count = try number(from: connection)
            if count == 0 { return }
            guard count < 4_000_000 else { throw SkyfallVoiceError("Vox sent a piece too large") }
            let bytes = try read(count * 4, from: connection)
            let samples = bytes.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
            piece(samples, rate)
        }
    }
}

/// When to start playing sound that is still being made.
///
/// On a quiet Mac the sound is made twice as fast as it plays, and it starts
/// with the first piece. On a busy one it can come slower than it plays:
/// started at once, it would stop and go. So the start waits until what has
/// come, together with what will come meanwhile, lasts to the end.
struct VoxPacing {
    /// What a character of text lasts when spoken, in seconds.
    static let secondsPerCharacter = 0.058
    /// The least that is kept ahead, against a single late piece.
    static let margin = 0.12

    let expected: Double
    private(set) var received = 0.0
    private var firstAt: Double?
    private var firstLength = 0.0

    init(characters: Int) {
        expected = Double(characters) * Self.secondsPerCharacter
    }

    /// A piece of `seconds` arrived at `now`. True when playing may begin.
    mutating func add(seconds: Double, at now: Double) -> Bool {
        received += seconds
        guard let firstAt else {
            self.firstAt = now
            firstLength = seconds
            // Nothing is known about the pace yet; a short reply is all here.
            return received >= expected
        }
        let elapsed = now - firstAt
        guard elapsed > 0 else { return false }
        // Sound made per second of waiting, since the first piece.
        let pace = (received - firstLength) / elapsed
        let remaining = max(0, expected - received)
        let needed = pace >= 1 ? Self.margin : remaining * (1 - pace) + Self.margin
        return received >= needed
    }
}

@MainActor
final class VoxReplyPlayback: ReplyPlayback {
    private let audio = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var stream: VoxStream?
    private var completion: ((String?) -> Void)?
    /// Pieces handed to the player that it has not played to the end yet.
    private var waiting = 0
    private var complete = false
    private var heard = false
    private var pacing = VoxPacing(characters: 0)
    /// Pieces held back until playing may begin.
    private var held: [AVAudioPCMBuffer] = []
    private var playing = false

    func play(_ text: String, settings: VoiceSettings, completion: @escaping (String?) -> Void) {
        self.completion = completion
        pacing = VoxPacing(characters: text.count)
        let stream = VoxStream()
        self.stream = stream
        Thread.detachNewThread { [weak self] in
            do {
                try stream.run(text: text) { samples, rate in
                    Task { @MainActor in self?.schedule(samples, rate: rate, from: stream) }
                }
                Task { @MainActor in self?.finished(stream, failed: false, text: text) }
            } catch {
                Task { @MainActor in self?.finished(stream, failed: true, text: text) }
            }
        }
    }

    func stop() {
        completion = nil
        stream?.cancel()
        stream = nil
        held.removeAll()
        playing = false
        if player.engine != nil { player.stop() }
        audio.stop()
    }

    private func schedule(_ samples: [Float], rate: Int32, from stream: VoxStream) {
        guard self.stream === stream, !samples.isEmpty,
              let format = AVAudioFormat(standardFormatWithSampleRate: Double(rate), channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0]
        else { return }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        channel.update(from: samples, count: samples.count)
        do {
            if player.engine == nil {
                audio.attach(player)
                audio.connect(player, to: audio.mainMixerNode, format: format)
            }
            if !audio.isRunning { try audio.start() }
        } catch {
            return
        }
        heard = true
        held.append(buffer)
        let seconds = Double(samples.count) / Double(rate)
        if pacing.add(seconds: seconds, at: ProcessInfo.processInfo.systemUptime) || playing { begin(stream) }
    }

    /// Hands what was held back to the player, and starts it.
    private func begin(_ stream: VoxStream) {
        playing = true
        for buffer in held {
            waiting += 1
            player.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { @Sendable [weak self] _ in
                Task { @MainActor in
                    guard let self, self.stream === stream else { return }
                    self.waiting -= 1
                    self.endIfDone()
                }
            }
        }
        held.removeAll()
        if !player.isPlaying { player.play() }
    }

    private func finished(_ stream: VoxStream, failed: Bool, text: String) {
        guard self.stream === stream else { return }
        if failed, !heard {
            // Nothing was said: the system voice says all of it.
            let completion = completion
            stop()
            completion?(text)
            return
        }
        complete = true
        // All of it is here: nothing to wait for.
        if !held.isEmpty { begin(stream) }
        endIfDone()
    }

    private func endIfDone() {
        guard complete, waiting <= 0 else { return }
        let completion = completion
        stop()
        completion?(nil)
    }
}
