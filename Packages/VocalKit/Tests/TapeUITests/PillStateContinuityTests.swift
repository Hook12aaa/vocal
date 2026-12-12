import Foundation
import Testing
import VocalCore
@testable import TapeUI

@Suite struct PillStateContinuityTests {
    private let take = TakeID()

    @Test func listeningContinuesIntoListeningForTheSameTake() {
        let earlier = PillState.listening(.flat(0.2), takeStartedAt: PillFixtures.start, take: take)
        let later = PillState.listening(.flat(0.8), takeStartedAt: PillFixtures.start.addingTimeInterval(1), take: take)
        #expect(earlier.continues(into: later))
    }

    @Test func aJamDoesNotContinueIntoADifferentJam() {
        #expect(!PillState.jam(.micAccessOff).continues(into: .jam(.transcriptionFailed)))
    }

    @Test func aRecordingKeepsRecordingThroughANotice() {
        #expect(PillState.notice(.switchedToBuiltInMic, frame: nil).keepsRecording(take))
    }
}
