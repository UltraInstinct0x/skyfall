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

@Suite struct VoxPacingTests {
    /// Pieces of 0.16 s, one every `interval` seconds; when does playing begin?
    private func start(characters: Int, interval: Double) -> (at: Double, received: Double) {
        var pacing = VoxPacing(characters: characters)
        var now = 0.0
        while true {
            if pacing.add(seconds: 0.16, at: now) { return (now, pacing.received) }
            now += interval
        }
    }

    @Test func soundMadeFasterThanItPlaysStartsAtOnce() {
        // 75 characters are about 4.3 s; twice as fast as it plays.
        #expect(start(characters: 75, interval: 0.08).at <= 0.09)
    }

    @Test func soundMadeSlowerThanItPlaysWaitsUntilItLastsToTheEnd() {
        // Half as fast as it plays: what is held must cover half of the rest.
        let begun = start(characters: 75, interval: 0.32)
        let remaining = 75 * VoxPacing.secondsPerCharacter - begun.received
        #expect(begun.received >= remaining * 0.5)
        #expect(begun.at > 1)
    }

    @Test func aShortReplyThatIsAllThereStartsWithItsFirstPiece() {
        #expect(start(characters: 2, interval: 0.32).at == 0)
    }
}
