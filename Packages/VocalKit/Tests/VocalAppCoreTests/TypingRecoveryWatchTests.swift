import Testing
import VocalAppCore

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct TypingRecoveryWatchTests {
    private let hints = RecoveryHints()

    @Test func aReturnAfterAnAskSchedulesTheHintAfterFiveSeconds() async throws {
        let watch = hints.watch()
        watch.askStarted()
        watch.returnedToVocal(typingGranted: false)

        #expect(try await hints.sleeps.waitForRequests(1) == [.seconds(5)])
        try await hints.releaseAndSettle()
        #expect(hints.shown == 1)
    }

    @Test func aReturnWithoutAnAskSchedulesNothing() async throws {
        let watch = hints.watch()
        watch.returnedToVocal(typingGranted: false)

        try await hints.runOneHintThrough(watch)
        #expect(await hints.sleeps.requested == [.seconds(5)])
        #expect(hints.shown == 1)
    }

    @Test func aReturnWithTypingGrantedSchedulesNothing() async throws {
        let watch = hints.watch()
        watch.askStarted()
        watch.returnedToVocal(typingGranted: true)

        try await hints.runOneHintThrough(watch)
        #expect(await hints.sleeps.requested == [.seconds(5)])
        #expect(hints.shown == 1)
    }

    @Test func leavingBeforeTheDelayCancelsTheHint() async throws {
        let watch = hints.watch()
        watch.askStarted()
        watch.returnedToVocal(typingGranted: false)
        _ = try await hints.sleeps.waitForRequests(1)

        watch.cancelPendingHint()
        try await hints.releaseAndSettle()
        #expect(hints.shown == 0)
    }

    @Test func grantingTypingEndsTheWait() async throws {
        let watch = hints.watch()
        watch.askStarted()
        watch.typingGranted()
        watch.returnedToVocal(typingGranted: false)

        try await hints.runOneHintThrough(watch)
        #expect(await hints.sleeps.requested == [.seconds(5)])
        #expect(hints.shown == 1)
    }

    @Test func aSecondReturnRestartsTheWait() async throws {
        let watch = hints.watch()
        watch.askStarted()
        watch.returnedToVocal(typingGranted: false)
        _ = try await hints.sleeps.waitForRequests(1)

        watch.returnedToVocal(typingGranted: false)
        #expect(try await hints.sleeps.waitForRequests(2) == [.seconds(5), .seconds(5)])
        try await hints.releaseAndSettle()
        #expect(hints.shown == 1)
    }

    @Test func grantingTypingCancelsAPendingHint() async throws {
        let watch = hints.watch()
        watch.askStarted()
        watch.returnedToVocal(typingGranted: false)
        _ = try await hints.sleeps.waitForRequests(1)

        watch.typingGranted()
        try await hints.releaseAndSettle()
        #expect(hints.shown == 0)
    }
}
