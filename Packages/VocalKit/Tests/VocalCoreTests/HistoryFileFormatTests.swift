import Foundation
import Testing
@testable import VocalCore

@Suite struct HistoryFileFormatTests {
    @Test func aLeftoverTmpFileIsRemovedAtInit() throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        try FileManager.default.createDirectory(at: bench.directory, withIntermediateDirectories: true)
        let stray = bench.directory.appendingPathComponent("5-0.dictation.tmp")
        try Data("a\npartial".utf8).write(to: stray)
        _ = try bench.history()
        #expect(!FileManager.default.fileExists(atPath: stray.path))
    }

    @Test func aMalformedOrBadlyNamedFileIsSkippedAndDeleted() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("good", app: "a")
        let noNewline = bench.directory.appendingPathComponent("6-0.dictation")
        try Data("no newline".utf8).write(to: noNewline)
        let invalidUTF8 = bench.directory.appendingPathComponent("7-0.dictation")
        try Data([0x61, 0x0A, 0xFF, 0xFE]).write(to: invalidUTF8)
        let badlyNamed = bench.directory.appendingPathComponent("soon-0.dictation")
        try Data("a\ntext".utf8).write(to: badlyNamed)
        #expect(try await history.recent().map(\.text) == ["good"])
        #expect(!FileManager.default.fileExists(atPath: noNewline.path))
        #expect(!FileManager.default.fileExists(atPath: invalidUTF8.path))
        #expect(!FileManager.default.fileExists(atPath: badlyNamed.path))
    }

    @Test func aFileThatCannotBeReadRightNowIsSkippedAndKept() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("good", app: "a")
        let locked = bench.directory.appendingPathComponent("8-0.dictation")
        try Data("a\nlocked for now".utf8).write(to: locked)
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: locked.path)
        #expect(try await history.recent().map(\.text) == ["good"])
        #expect(FileManager.default.fileExists(atPath: locked.path))
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: locked.path)
        #expect(try await history.recent().map(\.text) == ["locked for now", "good"])
    }

    @Test func noAppIsStoredAsAnEmptyFirstLineAndReadBackAsNil() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        try await history.keep("text", app: nil)
        let stored = try String(contentsOf: bench.files()[0], encoding: .utf8)
        #expect(stored == "\ntext")
        #expect(try await history.recent().map(\.app) == [nil])
    }

    @Test func idAndFileNameKeepTheirByteFormat() {
        let name = HistoryEntryName(at: 1_700_000_000_123, seq: 4)
        #expect(name.id == "1700000000123-4")
        #expect(name.fileName == "1700000000123-4.dictation")
        #expect(HistoryEntryName(id: "1700000000123-4") == name)
    }

    @Test func aNonCanonicalNumberInTheNameIsSkippedAndDeleted() async throws {
        let bench = HistoryBench()
        defer { bench.remove() }
        let history = try bench.history()
        let leadingZero = bench.directory.appendingPathComponent("05-0.dictation")
        try Data("a\ntext".utf8).write(to: leadingZero)
        #expect(try await history.recent().isEmpty)
        #expect(!FileManager.default.fileExists(atPath: leadingZero.path))
    }

    @Test func anEncodedEntryDecodesToTheSameDictation() throws {
        let name = HistoryEntryName(at: 1_700_000_000_123, seq: 4)
        let data = HistoryEntryFile.encode(app: nil, text: " a\nb 🎙")
        let dictation = try #require(HistoryEntryFile.decode(data, name: name))
        #expect(dictation.id == name.id)
        #expect(dictation.at == name.date)
        #expect(dictation.app == nil)
        #expect(dictation.text == " a\nb 🎙")
    }
}
