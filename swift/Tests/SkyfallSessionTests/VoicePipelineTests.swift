import Foundation
import Testing
import SkyfallCore
@testable import SkyfallSession

// ---------------------------------------------------------------------------
// Voice pipeline — WAV replay through UnifiedVoiceSession for both engines.
// ---------------------------------------------------------------------------

// The voice models and Apple's speech assets are not in the repository, so a
// clean machine such as a CI runner skips these instead of failing.
private let hasParakeet = FileManager.default.fileExists(
    atPath: SkyfallCore.repoRoot().appendingPathComponent("models/voice/sherpa-onnx").path
)
private let onCI = ProcessInfo.processInfo.environment["CI"] != nil
/// A recording to replay through Nemotron. It downloads its model, and needs
/// the installed voice detector, so it runs only when it is asked for.
private let nemotronWav = ProcessInfo.processInfo.environment["SKYFALL_NEMOTRON_WAV"]

@Suite struct VoicePipelineTests {
    private var repoRoot: URL { SkyfallCore.repoRoot() }
    private var fixtureWav: URL {
        repoRoot.appendingPathComponent("bench/voice/echo-reply.wav")
    }
    private var modelsRoot: URL {
        repoRoot.appendingPathComponent("models")
    }

    @Test(
        "Parakeet replay through the unified voice session returns a transcript",
        .enabled(if: hasParakeet, "needs the voice models in models/voice")
    )
    func parakeetReplay() async throws {
        let driver = RealSession(
            micEnabled: false, modelsRoot: modelsRoot, voiceEngine: .parakeet
        )
        let text = try await driver.voiceCheck(wav: fixtureWav)
        #expect(!text.isEmpty)
    }

    @Test(
        "Apple SpeechAnalyzer replay through the unified voice session returns a transcript",
        .disabled(if: onCI, "CI runners do not have the speech assets")
    )
    func appleReplay() async throws {
        let driver = RealSession(
            micEnabled: false, modelsRoot: modelsRoot, voiceEngine: .appleSpeechAnalyzer
        )
        let text = try await driver.voiceCheck(wav: fixtureWav)
        #expect(!text.isEmpty)
    }

    @Test(
        "Nemotron replay through the unified voice session returns a transcript",
        .enabled(if: nemotronWav != nil, "set SKYFALL_NEMOTRON_WAV to a recording")
    )
    func nemotronReplay() async throws {
        let driver = RealSession(
            micEnabled: false, modelsRoot: SkyfallCore.modelRoot(), voiceEngine: .nemotron
        )
        let text = try await driver.voiceCheck(wav: URL(fileURLWithPath: nemotronWav ?? ""))
        print("nemotron heard: \(text)")
        #expect(!text.isEmpty)
    }
}
