import Foundation
import Testing

@testable import SkyfallCore

@Suite struct RightClickTests {
    private func element(_ label: String, role: String = "AXButton") -> Element {
        Element(id: label, role: role, label: label, x: 10, y: 10, width: 40, height: 20, enabled: true)
    }

    @Test func aRightClickNamesWhatToClick() {
        #expect(secondaryClickTarget("Right click on the video.") == "the video.")
        #expect(secondaryClickTarget("right-click Watch Stream") == "Watch Stream")
        #expect(secondaryClickTarget("Control click the file") == "the file")
        #expect(secondaryClickTarget("context menu of Downloads") == "Downloads")
        for other in ["Click on the video", "Right click", "press right", "right arrow", "click right here"] {
            #expect(secondaryClickTarget(other) == nil, "\(other)")
        }
    }

    @Test func aNameALetterOffIsReadFromTheScreen() {
        let screen = [element("Devin"), element("Recents"), element("Clock"), element("File", role: "AXMenuBarItem")]
        #expect(heardOnScreen("Click on the Devon tab", screen) == "Click on the devin tab")
        #expect(heardOnScreen("Show me the Devon tab.", screen) == "Show me the devin tab.")
        // A word that is on the screen, a verb, or text to type stays as it was said.
        #expect(heardOnScreen("Click on Devin", screen) == "Click on Devin")
        #expect(heardOnScreen("Click the Clock", screen) == "Click the Clock")
        #expect(heardOnScreen("type devon", screen) == "type devon")
        #expect(heardOnScreen("search for devon", screen) == "search for devon")
        // Two names as near: none is chosen.
        #expect(heardOnScreen("Click on Devon", screen + [element("Devan")]) == "Click on Devon")
        // A menu's name is no control to click.
        #expect(heardOnScreen("Click on Fila", screen) == "Click on Fila")
    }
}
