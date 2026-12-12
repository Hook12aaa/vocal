import Testing
@testable import VocalAudio

@Suite struct BoundInputTests {
    private let airPods = InputDeviceRecord.airPods
    private let builtInMic = InputDeviceRecord.builtInMic

    @Test func aChosenDeviceIsPinned() {
        let bound = BoundInput.chosen(airPods.id, for: .device(uid: airPods.uid), unitEverPinned: false)

        #expect(bound == BoundInput(device: airPods.id, pinned: true))
    }

    @Test func withNoChosenDeviceTheTakeFollowsTheSystemDefault() {
        let bound = BoundInput.chosen(builtInMic.id, for: .systemDefault, unitEverPinned: false)

        #expect(bound == BoundInput(device: builtInMic.id, pinned: false))
    }

    @Test func aUnitPinnedOnceNoLongerFollowsTheSystemDefaultAggregate() {
        let bound = BoundInput.chosen(builtInMic.id, for: .systemDefault, unitEverPinned: true)

        #expect(bound == BoundInput(device: builtInMic.id, pinned: true))
    }
}
