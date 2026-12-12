import Foundation
import Testing
@testable import VocalCore

@Suite struct HistoryWritesTests {
    @Test func keepsADictationAndListsItNewestFirst() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        bench.clock.set(milliseconds: 10)
        try await history.keep("one", app: "com.a")
        bench.clock.set(milliseconds: 20)
        try await history.keep("two", app: nil)
        let recent = try await history.recent()
        #expect(recent.map(\.text) == ["two", "one"])
        #expect(recent.map(\.app) == [nil, "com.a"])
        #expect(recent.map(\.at) == [Date(timeIntervalSince1970: 0.02), Date(timeIntervalSince1970: 0.01)])
    }

    @Test func sameInstantDictationsStayInOrder() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("one", app: "a")
        try await history.keep("two", app: "a")
        #expect(try await history.recent().map(\.text) == ["two", "one"])
    }

    @Test func roundTripsNewlinesEmojiAndLeadingSpacesExactly() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let text = " first line\nsecond 🎙️ line"
        try await bench.history().keep(text, app: "com.a")
        let reopened = try bench.history()
        #expect(try await reopened.recent().map(\.text) == [text])
    }

    @Test func withRetentionOffNothingIsWrittenButAnUntypedDictationIsStillRecent() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        bench.retention.set(.off)
        let history = try bench.history()
        try await history.keep("typed", app: "a")
        try await history.keepUntyped("lost", app: "a")
        #expect(try bench.files().isEmpty)
        #expect(try await history.recent().map(\.text) == ["lost"])
    }

    @Test func anUntypedDictationIsReplacedByTheNextDictation() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        bench.retention.set(.off)
        let history = try bench.history()
        try await history.keepUntyped("lost", app: "a")
        try await history.keep("typed", app: "a")
        #expect(try await history.recent().isEmpty)
    }

    @Test func anUntypedDictationOnDiskIsListedOnce() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keepUntyped("lost", app: "a")
        let recent = try await history.recent()
        #expect(recent.count == 1)
        #expect(try bench.files().map { $0.deletingPathExtension().lastPathComponent } == [recent[0].id])
    }

    @Test func aFailedWriteThrowsAndStillLeavesAnUntypedDictationRecent() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try bench.lock()
        await #expect(throws: (any Error).self) {
            try await history.keepUntyped("held", app: "com.a")
        }
        #expect(try await history.recent().map(\.text) == ["held"])
    }

    @Test func entriesAtTheSameInstantSortByTheirParsedSequence() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try Data("a\nninth".utf8).write(to: bench.directory.appendingPathComponent("5-9.dictation"))
        try Data("a\ntenth".utf8).write(to: bench.directory.appendingPathComponent("5-10.dictation"))
        bench.clock.set(milliseconds: 6)
        #expect(try await history.recent().map(\.text) == ["tenth", "ninth"])
    }

    @Test func recentThrowsWhenTheDirectoryCannotBeListed() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keepUntyped("held", app: nil)
        try FileManager.default.removeItem(at: bench.directory)
        try Data("not a directory".utf8).write(to: bench.directory)
        await #expect(throws: (any Error).self) { try await history.recent() }
    }
}
