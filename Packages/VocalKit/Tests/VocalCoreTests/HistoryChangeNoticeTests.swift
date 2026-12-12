import Foundation
import Testing
@testable import VocalCore

@Suite struct HistoryChangeNoticeTests {
    @Test func anExpiryThatRemovesNothingBecauseItCannotIsNotAnnounced() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("stuck", app: nil)
        try bench.lock()
        bench.clock.set(milliseconds: 25 * 3_600_000)

        await #expect(throws: (any Error).self) { try await history.expire() }

        try bench.unlock()
        #expect(bench.changes.value == 1)
    }

    @Test func keepAnnouncesOnce() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        #expect(bench.changes.value == 0)
        try await history.keep("one", app: nil)
        #expect(bench.changes.value == 1)
    }

    @Test func readingDoesNotAnnounce() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("one", app: nil)
        _ = try await history.recent()
        _ = try await history.nextExpiryAt()
        try await history.expire()
        #expect(bench.changes.value == 1)
    }

    @Test func expiryThatRemovesAnnounces() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("one", app: nil)
        bench.clock.set(milliseconds: 25 * 3_600_000)
        try await history.expire()
        #expect(bench.changes.value == 2)
        _ = try await history.recent()
        #expect(bench.changes.value == 2)
    }

    @Test func forgetUntypedAnnouncesOnlyWhenHeld() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keepUntyped("two", app: nil)
        #expect(bench.changes.value == 1)
        await history.forgetUntyped()
        #expect(bench.changes.value == 2)
        await history.forgetUntyped()
        #expect(bench.changes.value == 2)
    }

    @Test func deleteAnnouncesOnce() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("three", app: nil)
        try await history.delete(id: try await history.recent()[0].id)
        #expect(bench.changes.value == 2)
        try await history.keep("four", app: nil)
        try await history.deleteAll()
        #expect(bench.changes.value == 4)
    }
}
