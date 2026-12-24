import FluidAudio
import Foundation
import SkyfallCore
import SkyfallVoice

// ---------------------------------------------------------------------------
// NemotronEngine — Nemotron 3.5 streaming (multilingual) on the Neural Engine,
// through FluidAudio, behind the same voice activity detector Parakeet uses.
//
// The model hears 40 languages. It is told the one chosen in Settings and
// still hears words of another in between; left to guess, it takes short
// Turkish requests for other languages.
//
// It is a streaming model, and Skyfall hands it whole pieces of speech. Cut
// close, it loses the first word and the last one, and returns nothing for a
// short request. So every piece gets silence before and after it.
// ---------------------------------------------------------------------------

public enum NemotronEngineError: Error {
    case sherpaLibraryMissing
    case vadModelMissing
}

/// One piece of speech at a time: a partial and a final never share the model.
public actor NemotronRecognizer {
    /// The step the model takes; the longest one hears short requests best.
    public static let chunkMs = 2240
    /// Silence before and after a piece of speech, in samples at 16 kHz.
    static let leadSilence = 16000
    static let tailSilence = 40000

    private let manager: StreamingNemotronMultilingualAsrManager
    private var last: Task<String, Error>?

    /// Loads the model, and downloads it the first time.
    public init(language: String) async throws {
        let directory = try await StreamingNemotronMultilingualAsrManager.downloadVariant(
            languageCode: "auto", chunkMs: Self.chunkMs
        )
        manager = StreamingNemotronMultilingualAsrManager()
        try await manager.loadModels(from: directory)
        await manager.setLanguage(language)
    }

    public func transcribe(_ samples: [Float]) async throws -> String {
        let previous = last
        let manager = manager
        let task = Task { () throws -> String in
            _ = try? await previous?.value
            await manager.reset()
            let padded = [Float](repeating: 0, count: Self.leadSilence) + samples
                + [Float](repeating: 0, count: Self.tailSilence)
            _ = try await manager.process(samples: padded)
            return try await manager.finish()
        }
        last = task
        return try await task.value
    }
}

/// The detector and the recognizer, like `VoiceEngine` for Parakeet.
public final class NemotronEngine: @unchecked Sendable {
    public let library: SherpaLibrary
    public let recognizer: NemotronRecognizer
    public let segmenter: SpeechSegmenter

    public init(modelsRoot: URL, silenceMs: Double = 300, language: String) async throws {
        guard let libraryPath = sherpaLibraryPath(modelsRoot: modelsRoot) else {
            throw NemotronEngineError.sherpaLibraryMissing
        }
        setenv("DYLD_LIBRARY_PATH", sherpaLibraryDirectory(libraryPath).path, 1)
        library = try SherpaLibrary(path: libraryPath.path)
        let vadModel = modelsRoot.appendingPathComponent("voice/silero_vad_v5.onnx")
        guard FileManager.default.fileExists(atPath: vadModel.path) else {
            throw NemotronEngineError.vadModelMissing
        }
        let vad = try SherpaVad(
            library: library, vadModel: vadModel,
            settings: VadSettings(minSilenceDuration: Float(silenceMs / 1000))
        )
        segmenter = SpeechSegmenter(detector: vad)
        recognizer = try await NemotronRecognizer(language: language)
    }
}
