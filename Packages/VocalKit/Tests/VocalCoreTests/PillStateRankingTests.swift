import Testing
@testable import VocalCore

@Test func aJamOutranksAnythingEarlier() {
    #expect(PillState.jam(.storageFailed).prevailing(over: .landed(words: 1, typed: true)) == .jam(.storageFailed))
}

@Test func anEarlierJamOutranksALaterNonJam() {
    #expect(PillState.nothingHeard.prevailing(over: .jam(.modelMissing)) == .jam(.modelMissing))
}

@Test func withNoJamTheLaterWins() {
    #expect(PillState.nothingHeard.prevailing(over: nil) == .nothingHeard)
}
