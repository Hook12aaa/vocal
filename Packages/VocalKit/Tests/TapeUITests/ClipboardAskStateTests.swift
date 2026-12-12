import Testing
import VocalCore
@testable import TapeUI

@Suite struct ClipboardAskStateTests {
    @Test func allowedHidesTheRow() {
        #expect(ClipboardAskState(access: .allowed, turnOnTried: false) == .hidden)
        #expect(ClipboardAskState(access: .allowed, turnOnTried: true) == .hidden)
    }

    @Test func neverAskedOffersTurnOn() {
        #expect(ClipboardAskState(access: .neverAsked, turnOnTried: false) == .turnOn)
    }

    @Test func stillNeverAskedAfterTurnOnSaysToCopySomethingFirst() {
        #expect(ClipboardAskState(access: .neverAsked, turnOnTried: true) == .tryAgain)
    }

    @Test func askOrDeniedOpensSystemSettings() {
        #expect(ClipboardAskState(access: .askOrDenied, turnOnTried: false) == .openSettings)
        #expect(ClipboardAskState(access: .askOrDenied, turnOnTried: true) == .openSettings)
    }
}
