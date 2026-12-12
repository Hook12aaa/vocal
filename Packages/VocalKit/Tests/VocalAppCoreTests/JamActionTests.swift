import Testing
import VocalAppCore
import VocalCore

struct JamActionTests {
    @Test(arguments: [
        (JamReason.micAccessOff, JamAction.askForMic), (.typingAccessOff, .askForTyping), (.modelMissing, .showFirstRun),
        (.micUnavailable, .showPanel), (.transcriptionFailed, .retryFailedTake), (.micDisconnected, .retryFailedTake),
        (.storageFailed, .revealTakes),
    ])
    func eachJamHasOneFix(reason: JamReason, action: JamAction) {
        #expect(JamAction(reason) == action)
    }
}
