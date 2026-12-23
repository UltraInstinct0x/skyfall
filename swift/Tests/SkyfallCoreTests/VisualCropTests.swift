import Foundation
import Testing
@testable import SkyfallCore

@Suite struct VisualCropTests {
    @Test func scaledClipping() {
        let w = CGRect(x: -900, y: 100, width: 800, height: 600)
        let size = CGSize(width: 1600, height: 1200)
        let r = CGRect(x: -950, y: 110, width: 150, height: 80)
        #expect(visualPixelRect(r, window: w, pixels: size) == CGRect(x: 0, y: 20, width: 200, height: 160))
        #expect(visualPixelRect(CGRect(x: 100, y: 100, width: 30, height: 30), window: w, pixels: size) == nil)
    }

    @Test func routeSelection() {
        #expect(ImageRequest("Describe this image")?.underPointer == true)
        #expect(ImageRequest("What images are visible on this page?")?.kind == .describe)
        #expect(ImageRequest("What images are visible on this page?")?.underPointer == false)
        #expect(ImageRequest("Click the first image on this page")?.index == 0)
        #expect(ImageRequest("Is this a GIF?")?.underPointer == true)
        #expect(ImageRequest("Can you click the button?") == nil)
        #expect(ImageRequest("Is this a GIF?")?.asksAboutFormat("Is this a GIF?") == true)
    }
}
