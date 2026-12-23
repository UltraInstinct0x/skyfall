import Foundation
import Testing
@testable import SkyfallCore

@Suite struct ImageInventoryTests {
    let top = VisualImage(bounds: CGRect(x: 100, y: 40, width: 300, height: 200))
    let lower = VisualImage(bounds: CGRect(x: 10, y: 320, width: 200, height: 150), fileExtension: "png")

    @Test func pageOrderAndScope() throws {
        let chrome = VisualImage(bounds: CGRect(x: 1, y: 1, width: 32, height: 32), web: false)
        let scene = ImageInventory([lower, chrome, top])
        #expect(scene.images.count == 2)
        let first = try #require(ImageRequest("Click the first image on the page"))
        #expect(first.targets(in: scene, pointer: nil).first?.bounds == top.bounds)
        #expect(first.targets(in: ImageInventory([top], truncated: true), pointer: nil).isEmpty)
        #expect(ImageRequest("click all images") == nil)
        #expect(ImageRequest("click image and delete file") == nil)
    }

    @Test func pointerAndMetadata() throws {
        let scene = ImageInventory([top, lower])
        let q = try #require(ImageRequest("Highlight this image"))
        #expect(q.targets(in: scene, pointer: nil).isEmpty)
        #expect(q.targets(in: scene, pointer: CGPoint(x: 30, y: 340)).first?.bounds == lower.bounds)
        #expect(ImageRequest("highlight the gif")?.targets(in: scene, pointer: nil).isEmpty == true)
        #expect(ImageRequest("highlight all images")?.targets(in: scene, pointer: nil).count == 2)
    }
}
