import Foundation
import Testing
import SkyfallSession
@testable import SkyfallApp

/// Speaks aloud through the installed Vox server, so only when asked for.
private let voxText = ProcessInfo.processInfo.environment["SKYFALL_VOX_SAY"]

@MainActor
@Suite struct VoxReplyTests {
    @Test(
        "Vox says a reply to the end",
        .enabled(if: voxText != nil && VoxServer.isInstalled, "set SKYFALL_VOX_SAY and install scripts/vox")
    )
    func saysAReply() async {
        let playback = VoxReplyPlayback()
        let started = Date()
        let remaining: String? = await withCheckedContinuation { continuation in
            playback.play(voxText ?? "", settings: VoiceSettings()) { continuation.resume(returning: $0) }
        }
        print(String(format: "vox finished after %.2f s", Date().timeIntervalSince(started)))
        #expect(remaining == nil)
    }
}
