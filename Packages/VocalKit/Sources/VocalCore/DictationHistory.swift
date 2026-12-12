import Foundation
import os

public actor DictationHistory: DictationLog {
    private struct Entry {
        let dictation: Dictation
        let name: HistoryEntryName
    }

    private static let partialExtension = "tmp"
    private static let log = Logger.vocal(.history)

    private let directory: URL
    private let clock: any DateProviding
    private let retention: @Sendable () -> Retention
    private let onChange: @Sendable () -> Void
    private var untyped: Entry?
    private var sequence = 0

    public init(directory: URL, clock: any DateProviding, retention: @escaping @Sendable () -> Retention,
                onChange: @escaping @Sendable () -> Void) throws {
        self.directory = directory
        self.clock = clock
        self.retention = retention
        self.onChange = onChange
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for partial in try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        where partial.pathExtension == Self.partialExtension {
            try FileManager.default.removeItem(at: partial)
        }
    }

    public func keep(_ text: String, app: String?) throws {
        defer { onChange() }
        expireLogging(before: "keeping a dictation")
        untyped = nil
        let name = reserveName()
        try writeIfRetained(text, app: app, as: name)
    }

    public func keepUntyped(_ text: String, app: String?) throws {
        defer { onChange() }
        expireLogging(before: "keeping a dictation")
        let name = reserveName()
        untyped = Entry(dictation: Dictation(id: name.id, at: name.date, app: app, text: text), name: name)
        try writeIfRetained(text, app: app, as: name)
    }

    public func forgetUntyped() {
        guard untyped != nil else { return }
        untyped = nil
        onChange()
    }

    public func recent() throws -> [Dictation] {
        expireLogging(before: "listing it")
        var all = try readAll()
        if let held = untyped, !all.contains(where: { $0.dictation.id == held.dictation.id }) {
            all.append(held)
        }
        return all.sorted { $0.name > $1.name }.map(\.dictation)
    }

    public func delete(id: String) throws {
        defer { onChange() }
        if untyped?.dictation.id == id {
            untyped = nil
        }
        try remove(directory.appendingPathComponent("\(id).\(HistoryEntryName.fileExtension)"))
    }

    public func deleteAll() throws {
        defer { onChange() }
        untyped = nil
        let outcome = removeEach(try listing().filter { [HistoryEntryName.fileExtension, Self.partialExtension].contains($0.pathExtension) })
        if let failure = outcome.failure {
            throw failure
        }
    }

    public func expire() throws {
        let current = retention()
        let cutoff = nowMilliseconds() - Self.milliseconds(of: current)
        var changed = false
        defer { if changed { onChange() } }
        if let held = untyped, current != .off, held.name.at < cutoff {
            untyped = nil
            changed = true
        }
        let outcome = removeEach(try named().filter { current == .off || $0.name.at < cutoff }.map(\.file))
        changed = changed || outcome.removed > 0
        if let failure = outcome.failure {
            throw failure
        }
    }

    public func nextExpiryAt() throws -> Date? {
        guard let oldest = try named().map(\.name.at).min() else { return nil }
        return HistoryEntryName.date(milliseconds: oldest + Self.milliseconds(of: retention()))
    }

    private func nowMilliseconds() -> Int64 {
        HistoryEntryName.milliseconds(of: clock.now())
    }

    private func expireLogging(before action: StaticString) {
        do {
            try expire()
        } catch {
            Self.log.error("Expiring history before \(action.description, privacy: .public) failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func reserveName() -> HistoryEntryName {
        let at = nowMilliseconds()
        while true {
            let name = HistoryEntryName(at: at, seq: sequence)
            sequence += 1
            if !FileManager.default.fileExists(atPath: directory.appendingPathComponent(name.fileName).path) {
                return name
            }
        }
    }

    private func writeIfRetained(_ text: String, app: String?, as name: HistoryEntryName) throws {
        guard retention() != .off else { return }
        let target = directory.appendingPathComponent(name.fileName)
        let partial = target.appendingPathExtension(Self.partialExtension)
        try HistoryEntryFile.encode(app: app, text: text).write(to: partial)
        do {
            try FileManager.default.moveItem(at: partial, to: target)
        } catch {
            discardPartial(partial)
            throw error
        }
    }

    private func discardPartial(_ partial: URL) {
        do {
            try FileManager.default.removeItem(at: partial)
        } catch {
            Self.log.error("Removing a partial history file failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func listing() throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
    }

    private func named() throws -> [(file: URL, name: HistoryEntryName)] {
        try listing().filter { $0.pathExtension == HistoryEntryName.fileExtension }.compactMap { file in
            guard let name = HistoryEntryName(fileName: file.lastPathComponent) else {
                discard(file)
                return nil
            }
            return (file, name)
        }
    }

    private func readAll() throws -> [Entry] {
        try named().compactMap { file, name in
            let data: Data
            do {
                data = try Data(contentsOf: file)
            } catch {
                Self.log.error("Reading a history file failed, it is kept: \(String(describing: error), privacy: .public)")
                return nil
            }
            guard let dictation = HistoryEntryFile.decode(data, name: name) else {
                discard(file)
                return nil
            }
            return Entry(dictation: dictation, name: name)
        }
    }

    @discardableResult
    private func remove(_ file: URL) throws -> Bool {
        do {
            try FileManager.default.removeItem(at: file)
            return true
        } catch let error as CocoaError where error.code == .fileNoSuchFile {
            return false
        }
    }

    private func removeEach(_ files: [URL]) -> (removed: Int, failure: (any Error)?) {
        var removed = 0
        var firstFailure: (any Error)?
        for file in files {
            do {
                if try remove(file) { removed += 1 }
            } catch {
                firstFailure = firstFailure ?? error
            }
        }
        return (removed, firstFailure)
    }

    private func discard(_ file: URL) {
        do {
            try remove(file)
        } catch {
            Self.log.error("Removing a malformed history file failed: \(String(describing: error), privacy: .public)")
        }
    }

    private static func milliseconds(of retention: Retention) -> Int64 {
        Int64(retention.seconds * 1000)
    }
}
