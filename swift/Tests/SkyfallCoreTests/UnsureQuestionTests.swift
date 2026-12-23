import Testing
@testable import SkyfallCore

@Test func onlyGenericUncertaintyUsesTheChime() {
    #expect(isUnsureQuestion(unsureQuestion("Test?!")))
    #expect(!isUnsureQuestion("Did you mean Save?"))
    #expect(!isUnsureQuestion("Which field did you mean?"))
    #expect(!isUnsureQuestion("Can you say it another way?"))
}
