import Foundation
import Testing
import TestFixtures
import VocalCore

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ReinsertTests {
    @Test func withTypingOffItCopiesAndJamsTypingAccessOff() async throws {
        let h = try ControllerHarness(focus: [], typingGranted: false)

        await h.controller.reinsert("from history")

        #expect(h.inserter.log == [.copy("from history")])
        #expect(h.controller.state == .jam(.typingAccessOff))
    }

    @Test func aReinsertWhoseCopyFailsJamsTypingAccessOff() async throws {
        let h = try ControllerHarness(focus: [nil], typingGranted: true, inserter: FakeInserter(failCopy: true))

        await h.controller.reinsert("x")

        #expect(h.controller.state == .jam(.typingAccessOff))
    }

    @Test func intoAnAppInFrontThatTakesThePasteItLandsTyped() async throws {
        let h = try ControllerHarness(focus: [noteX])

        await h.controller.reinsert("back again now")

        #expect(h.inserter.log == [.type("back again now")])
        #expect(h.controller.state == .landed(words: 3, typed: true))
        #expect(h.focus.unconsumed == 0)
    }

    @Test func aPasteTheAppNeverTakesIsMissed() async throws {
        let h = try ControllerHarness(focus: [noteX], inserter: FakeInserter(pasteOutcome: .ignored))

        await h.controller.reinsert("back again now")

        #expect(h.inserter.log == [.type("back again now")])
        #expect(h.controller.state == .missed(words: 3))
    }

    @Test func withNoAppInFrontItCopiesAndLandsUntyped() async throws {
        let h = try ControllerHarness(focus: [nil])

        await h.controller.reinsert("back again now")

        #expect(h.inserter.log == [.copy("back again now")])
        #expect(h.controller.state == .landed(words: 3, typed: false))
    }

    @Test func aTypeThatFailsJamsTypingAccessOff() async throws {
        let h = try ControllerHarness(focus: [noteX], inserter: FakeInserter(failType: true))

        await h.controller.reinsert("back again now")

        #expect(h.controller.state == .jam(.typingAccessOff))
    }

    @Test func reinsertDoesNotWriteHistory() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX, noteX], inserter: FakeInserter(pasteOutcome: .ignored))
        let a = try await h.recordTake(number: 1)
        await h.transcriber.resolve(a, with: .success("never pasted in"))
        try await h.waitUntilQueueDrains()
        let kept = try await h.history.recent()
        let changes = h.historyChanges.value

        await h.controller.reinsert("never pasted in")

        #expect(h.inserter.log == [.type("never pasted in"), .type("never pasted in")])
        #expect(try await h.history.recent() == kept)
        #expect(try FileManager.default.contentsOfDirectory(atPath: h.historyDirectory.path).count == 1)
        #expect(h.historyChanges.value == changes)
    }

    @Test func reinsertWhileATakeIsTypingWaitsUntilThatTakesTypeReturns() async throws {
        let held = HeldSleeps()
        let inserter = FakeInserter(holdingType: held)
        let h = try ControllerHarness(focus: [noteX, noteX, noteY], inserter: inserter, sleep: { interval in
            inserter.note(.settled(interval))
        })
        let a = try await h.recordTake(number: 1)
        await h.transcriber.resolve(a, with: .success("first take"))
        _ = try await held.waitForRequests(1)

        let reinserting = Task { await h.controller.reinsert("from history") }
        await held.release()
        await reinserting.value
        try await h.waitUntilQueueDrains()

        #expect(Array(h.inserter.log.prefix(3)) == [.type("first take"), .settled(.milliseconds(300)), .type("from history")])
        #expect(h.focus.unconsumed == 0)
    }

    @Test func aTakeThatLandsWhileReinsertIsTypingWaitsForIt() async throws {
        let held = HeldSleeps()
        let inserter = FakeInserter(holdingType: held)
        let h = try ControllerHarness(focus: [noteY, noteX, noteX], inserter: inserter, sleep: { interval in
            inserter.note(.settled(interval))
        })
        let reinserting = Task { await h.controller.reinsert("from history") }
        _ = try await held.waitForRequests(1)
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .success("first take"))
        await held.release()
        await reinserting.value
        try await h.waitUntilQueueDrains()

        #expect(Array(h.inserter.log.prefix(3)) == [.type("from history"), .settled(.milliseconds(300)), .type("first take")])
        #expect(h.controller.state == .landed(words: 2, typed: true))
    }
}
