import Testing
@testable import SkyfallSession

@Suite struct PointerModeTests {
    @Test func preferences() {
        #expect(PointerMode.resolved(nil) == .follow)
        #expect(PointerMode.resolved("unknown") == .follow)
        #expect(PointerMode.resolved("independent") == .independent)
        #expect(PointerMode.resolved("never") == .never)
    }
}
