import Foundation
import Testing
@testable import VocalCore

@Suite struct HistoryExpiryTests {
    @Test func expireDeletesEntriesOlderThanTheRetention() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        bench.retention.set(.oneHour)
        let history = try bench.history()
        try await history.keep("old", app: "a")
        bench.clock.set(milliseconds: 3_600_001)
        try await history.expire()
        #expect(try bench.files().isEmpty)
        #expect(try await history.recent().isEmpty)
    }

    @Test func shorteningRetentionTakesEffectOnTheNextRecent() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("old", app: "a")
        bench.clock.set(milliseconds: 3_600_001)
        #expect(try await history.recent().count == 1)
        bench.retention.set(.oneHour)
        #expect(try await history.recent().isEmpty)
        #expect(try bench.files().isEmpty)
    }

    @Test func switchingToOffDeletesEverythingKept() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("a", app: "a")
        try await history.keep("b", app: "a")
        bench.retention.set(.off)
        #expect(try await history.recent().isEmpty)
        #expect(try bench.files().isEmpty)
    }

    @Test func expireJudgesAgeByTheFileNameWithoutReadingContents() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        bench.retention.set(.oneHour)
        let history = try bench.history()
        let old = bench.directory.appendingPathComponent("0-0.dictation")
        try Data([0xFF, 0xFE, 0x00]).write(to: old)
        bench.clock.set(milliseconds: 3_600_001)
        try await history.expire()
        #expect(!FileManager.default.fileExists(atPath: old.path))
    }

    @Test func nextExpiryAtIsTheOldestPlusRetentionAndNilWhenEmpty() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        bench.retention.set(.oneHour)
        let history = try bench.history()
        #expect(try await history.nextExpiryAt() == nil)
        bench.clock.set(milliseconds: 100)
        try await history.keep("a", app: "a")
        bench.clock.set(milliseconds: 200)
        try await history.keep("b", app: "a")
        #expect(try await history.nextExpiryAt() == Date(timeIntervalSince1970: 3600.1))
    }

    @Test func keepExpiresOlderEntriesBeforeItWrites() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        bench.retention.set(.oneHour)
        let history = try bench.history()
        try await history.keep("old", app: "a")
        bench.clock.set(milliseconds: 3_600_001)
        try await history.keep("new", app: "a")
        #expect(try bench.files().map(\.lastPathComponent) == ["3600001-1.dictation"])
    }

    @Test func expireThatCannotRemoveAnExpiredFileThrows() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        bench.retention.set(.oneHour)
        let history = try bench.history()
        try await history.keep("old", app: "a")
        bench.clock.set(milliseconds: 3_600_001)
        try bench.lock()
        await #expect(throws: (any Error).self) { try await history.expire() }
        try bench.unlock()
        #expect(try bench.files().count == 1)
    }

    @Test func switchingToOffThatCannotRemoveAFileThrowsOnExpire() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("a", app: "a")
        bench.retention.set(.off)
        try bench.lock()
        await #expect(throws: (any Error).self) { try await history.expire() }
    }

    @Test func nextExpiryAtThrowsWhenTheDirectoryCannotBeListed() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try FileManager.default.removeItem(at: bench.directory)
        try Data("not a directory".utf8).write(to: bench.directory)
        await #expect(throws: (any Error).self) { try await history.nextExpiryAt() }
    }
}
