import Testing
@testable import SkyfallCore

@Suite struct SpokenChordTests {
    private func chord(_ request: String) -> String? {
        guard case .single(.press(let combo))? = parseRequest(request) else { return nil }
        return combo.keys
    }

    @Test func spokenModifiers() {
        #expect(chord("Press command tab.") == "cmd+tab")
        #expect(chord("press command plus tab") == "cmd+tab")
        #expect(chord("press command and tab") == "cmd+tab")
        #expect(chord("control shift tab") == "shift+ctrl+tab")
        #expect(chord("option space") == "opt+space")
        #expect(chord("press control + tab") == "ctrl+tab")
        #expect(chord("hold command and press K") == "cmd+k")
        #expect(chord("press cmd+tab") == "cmd+tab")
        #expect(keyRequest("hit the command tab key")?.keys == "cmd+tab")
    }

    @Test(arguments: ["option A", "press option option", "hold command", "press command plus plus tab",
                      "press shift shift tab", "press command save", "press command tab then open mail",
                      "type command tab", "highlight option space", "open command tab"])
    func noSingleChord(_ request: String) {
        #expect(chord(request) == nil)
    }
}
