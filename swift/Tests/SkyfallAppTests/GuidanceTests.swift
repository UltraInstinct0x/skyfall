import AppKit
import Testing
@testable import SkyfallApp

@MainActor
@Suite struct GuidanceTests {
    @Test func edgePlacement() {
        let size = CGSize(width: 1440, height: 900)
        let a = GuidanceLayer.anchor(CGRect(x: 0, y: 0, width: 30, height: 30), size: size)
        let b = GuidanceLayer.anchor(CGRect(x: 1410, y: 870, width: 30, height: 30), size: size)
        #expect(a.x >= 118 && a.y > 30)
        #expect(b.x <= 1322 && b.y < 870)
    }
}
