import Testing
@testable import SkyfallSession

@Suite struct ConfirmationControlTests {
    @Test func exactLabels() {
        #expect(RequestGate.confirmationControl("Allow once!") == .allowOnce)
        #expect(RequestGate.confirmationControl("Proceed.") == .allowOnce)
        #expect(RequestGate.confirmationControl("Deny") == .deny)
        #expect(RequestGate.confirmationControl("Just show me") == .showOnly)
        #expect(RequestGate.confirmationControl("Always allow") == .hardware)
    }

    @Test(arguments: ["do not allow", "no, allow", "allow all apps", "click allow", "allow then delete", "allow or deny"])
    func neverAcceptAmbiguous(_ phrase: String) {
        #expect(RequestGate.confirmationControl(phrase) != .allowOnce)
    }
}
