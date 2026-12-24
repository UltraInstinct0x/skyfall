import Foundation
import Testing
@testable import SkyfallCore

/// How long pointing at something in a picture takes with the installed model.
/// Loads the 3 GB model, so only when asked for: SKYFALL_VISION_BENCH=<picture>,
/// SKYFALL_LITERT_LIB and SKYFALL_DISPATCH_DIR for the libraries.
private let picture = ProcessInfo.processInfo.environment["SKYFALL_VISION_BENCH"]

@Suite struct VisionSpeedTests {
    @Test(.enabled(if: picture != nil))
    func pointing() throws {
        let environment = ProcessInfo.processInfo.environment
        let model = try FfiModel(
            model: SkyfallCore.modelRoot().appendingPathComponent(LITERT_MODEL_FILENAME),
            libOverride: environment["SKYFALL_LITERT_LIB"].map { URL(fileURLWithPath: $0) },
            dispatchOverride: environment["SKYFALL_DISPATCH_DIR"].map { URL(fileURLWithPath: $0) }
        )
        let loadStarted = Date()
        _ = try model.ensureReady()
        print(String(format: "vision bench: loaded in %.1f s", Date().timeIntervalSince(loadStarted)))
        let image = URL(fileURLWithPath: picture ?? "")
        for target in ["blue Search button", "Search button", "blue Search button"] {
            let started = Date()
            let point = try model.ground(image: image, target: target)
            print(String(format: "vision bench: %.2f s -> (%d, %d) for %@", Date().timeIntervalSince(started), point.x, point.y, target))
        }
    }
}
