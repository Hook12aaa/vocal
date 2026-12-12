import Foundation
import Testing
@testable import VocalCore

@Suite struct HistoryDeletionTests {
    @Test func deleteAllLeavesFilesThatAreNotHistory() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("a", app: "a")
        let foreign = bench.directory.appendingPathComponent("notes.txt")
        try Data("mine".utf8).write(to: foreign)
        let partial = bench.directory.appendingPathComponent("9-0.dictation.tmp")
        try Data("a\npartial".utf8).write(to: partial)
        try await history.deleteAll()
        #expect(try bench.files().isEmpty)
        #expect(!FileManager.default.fileExists(atPath: partial.path))
        #expect(FileManager.default.fileExists(atPath: foreign.path))
    }

    @Test func deleteAllThatCannotRemoveAFileThrows() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("a", app: "a")
        try bench.lock()
        await #expect(throws: (any Error).self) { try await history.deleteAll() }
        try bench.unlock()
        #expect(try bench.files().count == 1)
    }

    @Test func deleteThatCannotRemoveTheFileThrows() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("a", app: "a")
        let id = try await history.recent()[0].id
        try bench.lock()
        await #expect(throws: (any Error).self) { try await history.delete(id: id) }
        try bench.unlock()
        #expect(try await history.recent().map(\.id) == [id])
    }

    @Test func deletingAnEntryAlreadyGoneSucceeds() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("a", app: "a")
        let id = try await history.recent()[0].id
        try FileManager.default.removeItem(at: bench.files()[0])
        try await history.delete(id: id)
        #expect(try await history.recent().isEmpty)
    }

    @Test func deleteRemovesOneKeptEntry() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("a", app: "a")
        try await history.keep("b", app: "a")
        try await history.delete(id: try await history.recent()[0].id)
        #expect(try await history.recent().map(\.text) == ["a"])
    }

    @Test func deleteRemovesTheUntypedSlot() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        bench.retention.set(.off)
        let history = try bench.history()
        try await history.keepUntyped("lost", app: "a")
        try await history.delete(id: try await history.recent()[0].id)
        #expect(try await history.recent().isEmpty)
    }

    @Test func deleteAllClearsKeptAndUntyped() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("a", app: "a")
        try await history.keepUntyped("c", app: "a")
        try await history.deleteAll()
        #expect(try await history.recent().isEmpty)
        #expect(try bench.files().isEmpty)
    }
}
