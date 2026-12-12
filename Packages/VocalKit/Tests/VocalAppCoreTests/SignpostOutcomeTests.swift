import Foundation
import Testing
import VocalAppCore
import VocalCore

struct SignpostOutcomeTests {
    private static let take = TakeID(UUID(uuidString: "00000000-0000-0000-0000-00000000000A")!)
    private static let quiet = SignalFrame(level: 0, bands: Array(repeating: 0, count: SignalFrame.bandCount))
    private static let listening = PillState.listening(quiet, takeStartedAt: Date(timeIntervalSince1970: 0), take: take)

    @Test(arguments: [
        (PillState.starting(take: take), String?.none),
        (listening, "listening"),
        (.idle, "did not start"),
        (.notice(.switchedToBuiltInMic, frame: nil), "did not start"),
        (.reading(progress: nil, take: take), "did not start"),
        (.landed(words: 3, typed: true), "did not start"),
        (.missed(words: 3), "did not start"),
        (.nothingHeard, "did not start"),
        (.jam(.micAccessOff), "did not start"),
    ])
    func clickToListeningOutcomes(state: PillState, outcome: String?) {
        #expect(SignpostOutcome.clickToListening(after: state) == outcome)
    }

    @Test(arguments: [
        (PillState.landed(words: 3, typed: true), String?.some("typed")),
        (.landed(words: 3, typed: false), "copied"),
        (.missed(words: 3), "missed"),
        (.nothingHeard, "nothing typed"),
        (.jam(.transcriptionFailed), "nothing typed"),
        (.idle, "nothing typed"),
        (.notice(.switchedToBuiltInMic, frame: nil), "nothing typed"),
        (.starting(take: take), nil),
        (listening, nil),
        (.reading(progress: 0.5, take: take), nil),
    ])
    func stopToTypedOutcomes(state: PillState, outcome: String?) {
        #expect(SignpostOutcome.stopToTyped(after: state) == outcome)
    }
}
