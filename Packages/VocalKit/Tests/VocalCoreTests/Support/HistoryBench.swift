import Foundation
import Testing
@testable import VocalCore

struct HistoryBench {
    let root = FileManager.default.temporaryDirectory
        .appendingPathComponent("HistoryBench-\(UUID().uuidString)", isDirectory: true)
    let clock = SettableClock()
    let retention = FakeRetention(.oneDay)
    let changes = ChangeCount()

    var directory: URL { root.appendingPathComponent("history", isDirectory: true) }

    func history() throws -> DictationHistory {
        let retention = retention
        let changes = changes
        return try DictationHistory(directory: directory, clock: clock, retention: { retention.value },
                                    onChange: { changes.increment() })
    }

    func files(withExtension pathExtension: String = "dictation") throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == pathExtension }
    }

    func lock() throws {
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: directory.path)
    }

    func unlock() throws {
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: directory.path)
    }

    func remove() {
        do {
            if FileManager.default.fileExists(atPath: directory.path) {
                try unlock()
            }
            try FileManager.default.removeItem(at: root)
        } catch {
            Issue.record("failed to remove \(root.path): \(error)")
        }
    }
}
