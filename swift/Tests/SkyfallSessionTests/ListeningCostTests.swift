import Foundation
import Testing
import SkyfallCore
import SkyfallVoice
@testable import SkyfallSession

/// What listening to someone who keeps talking costs: a recording is played
/// to the voice session at the speed a microphone delivers it, and the
/// processor time is counted. Takes as long as the recording, and needs the
/// installed voice models, so only when asked for: SKYFALL_LISTEN_WAV=<wav>.
private let recording = ProcessInfo.processInfo.environment["SKYFALL_LISTEN_WAV"]

private func processorSeconds() -> Double {
    var usage = rusage()
    getrusage(RUSAGE_SELF, &usage)
    func seconds(_ time: timeval) -> Double { Double(time.tv_sec) + Double(time.tv_usec) / 1_000_000 }
    return seconds(usage.ru_utime) + seconds(usage.ru_stime)
}

@MainActor
@Suite struct ListeningCostTests {
    @Test(.enabled(if: recording != nil))
    func listeningToContinuousSpeech() async throws {
        let samples = try WavFile.readMono16k(URL(fileURLWithPath: recording ?? "")).samples
        let session = UnifiedVoiceSession(kind: .parakeet)
        var partials = 0
        var finals: [String] = []
        session.setHandler { event in
            switch event {
            case .partial: partials += 1
            case .final(let text, _, _): finals.append(text)
            default: break
            }
        }
        try await session.start(modelsRoot: SkyfallCore.modelRoot())
        let before = processorSeconds()
        let started = Date()
        var offset = 0
        while offset < samples.count {
            let end = min(offset + 1600, samples.count)
            session.feeder.feed(Array(samples[offset..<end]))
            offset = end
            try await Task.sleep(for: .milliseconds(100))
        }
        await session.flush()
        let cost = processorSeconds() - before
        let length = Double(samples.count) / 16000
        print(String(
            format: "listening cost: %.1f s of speech, %.1f s of processor (%.0f%% of one core), %d partials, %d finals, %.1f s wall",
            length, cost, cost / length * 100, partials, finals.count, Date().timeIntervalSince(started)
        ))
        print("listening heard: \(finals.joined(separator: " | ").prefix(300))")
        session.stop()
    }
}

@MainActor
@Suite struct PartialPacingTests {
    @Test func aRequestIsReadAtTheUsualPace() {
        #expect(UnifiedVoiceSession.partialInterval(base: 1000, buffered: 16000) == 1000)
        #expect(UnifiedVoiceSession.partialInterval(base: 1000, buffered: UnifiedVoiceSession.requestSamples) == 1000)
    }

    @Test func talkThatGoesOnIsReadLessAndLessOften() {
        let eight = UnifiedVoiceSession.partialInterval(base: 1000, buffered: 8 * 16000)
        let twenty = UnifiedVoiceSession.partialInterval(base: 1000, buffered: 20 * 16000)
        #expect(eight == 4000)
        #expect(twenty == 10000)
    }
}
