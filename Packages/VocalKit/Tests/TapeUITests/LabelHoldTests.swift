import Combine
import Foundation
import Testing
import VocalCore
@testable import TapeUI

@MainActor
@Suite struct LabelHoldTests {
    private let take = TakeID()

    private func landedModel(_ clock: ManualClock, outcome: PillState) -> PillViewModel {
        let vm = PillViewModel(clock: clock, sleep: { clock.sleep($0) }, labelHold: PillFixtures.labelHold)
        let frame = SignalFrame.flat(0.6)
        vm.listen(frame, times: 30, take: take)
        vm.apply(.reading(progress: nil, take: take))
        vm.apply(outcome)
        return vm
    }

    @Test(arguments: [PillState.landed(words: 24, typed: true), .nothingHeard])
    func labelHoldsThenPresentsIdle(outcome: PillState) async {
        let clock = ManualClock(PillFixtures.start)
        var publishes: [(at: TimeInterval, timeDriven: Bool)] = []
        let vm = PillViewModel(clock: clock, sleep: { clock.sleep($0) }, labelHold: PillFixtures.labelHold)
        let subscription = vm.objectWillChange.sink { [unowned vm] in
            publishes.append((clock.now().timeIntervalSince(PillFixtures.start), vm.isTimeDriven))
        }
        let frame = SignalFrame.flat(0.6)
        vm.listen(frame, times: 30, take: take)
        vm.apply(.reading(progress: nil, take: take))
        vm.apply(outcome)
        #expect(vm.presented == outcome)
        #expect(!vm.isTimeDriven)
        publishes.removeAll()

        await vm.hold?.value

        #expect(clock.now() == PillFixtures.start.addingTimeInterval(PillFixtures.labelHold / .seconds(1)))
        #expect(publishes.contains { abs($0.at - PillFixtures.labelHold / .seconds(1)) < 1e-6 })
        #expect(vm.state == outcome)
        #expect(vm.presented == .idle)
        #expect(!vm.isTimeDriven)
        #expect(PillView.size(for: vm.presented) == PillView.size(for: .idle))
        #expect(vm.face(at: clock.now(), reduceMotion: false).isIdle)
        subscription.cancel()
    }

    @Test func labelFadesToTheRestingMessage() async {
        let clock = ManualClock(PillFixtures.start)
        let vm = landedModel(clock, outcome: .landed(words: 3, typed: true))
        vm.resting = .jam(.transcriptionFailed)
        await vm.hold?.value
        #expect(vm.presented == .jam(.transcriptionFailed))
    }

    @Test func restingChangesShowOnceTheLabelHasFaded() async {
        let clock = ManualClock(PillFixtures.start)
        let vm = landedModel(clock, outcome: .landed(words: 3, typed: true))
        await vm.hold?.value
        #expect(vm.presented == .idle)
        vm.resting = .jam(.transcriptionFailed)
        #expect(vm.presented == .jam(.transcriptionFailed))
        vm.resting = .idle
        #expect(vm.presented == .idle)
    }

    @Test func restingWaitsBehindALabelStillShowing() {
        let vm = landedModel(ManualClock(PillFixtures.start), outcome: .landed(words: 3, typed: true))
        vm.resting = .jam(.transcriptionFailed)
        #expect(vm.presented == .landed(words: 3, typed: true))
    }

    @Test func repeatedOutcomeAfterFadeStaysIdle() async {
        let clock = ManualClock(PillFixtures.start)
        let vm = landedModel(clock, outcome: .landed(words: 3, typed: true))
        await vm.hold?.value
        vm.apply(.landed(words: 3, typed: true))
        #expect(vm.presented == .idle)
    }

    @Test func jamWaitsForAction() async {
        let clock = ManualClock(PillFixtures.start)
        let vm = PillViewModel(clock: clock, sleep: { clock.sleep($0) }, labelHold: PillFixtures.labelHold)
        vm.apply(.jam(.micAccessOff))
        #expect(vm.hold == nil)
        #expect(vm.presented == .jam(.micAccessOff))
        #expect(!vm.isTimeDriven)
    }

    @Test func newTakeCancelsTheHold() async {
        let clock = ManualClock(PillFixtures.start)
        let vm = landedModel(clock, outcome: .landed(words: 3, typed: true))
        let pending = vm.hold
        let frame = SignalFrame.flat(0.5)
        vm.apply(.listening(frame, takeStartedAt: PillFixtures.start.addingTimeInterval(1), take: TakeID()))
        await pending?.value
        guard case .listening = vm.presented else {
            Issue.record("a new take must not be replaced by the old label's fade")
            return
        }
    }
}
