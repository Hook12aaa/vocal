import Foundation

struct VocalDirectories {
    let takes: URL
    let history: URL
    let models: URL

    init(fileManager: FileManager) throws {
        let vocal = try fileManager
            .url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent("Vocal", isDirectory: true)
        takes = vocal.appendingPathComponent("Takes", isDirectory: true)
        history = vocal.appendingPathComponent("History", isDirectory: true)
        models = vocal.appendingPathComponent("Models", isDirectory: true)
    }

    func excludeHistoryFromBackup() throws {
        var backup = URLResourceValues()
        backup.isExcludedFromBackup = true
        var historyFolder = history
        try historyFolder.setResourceValues(backup)
    }
}
