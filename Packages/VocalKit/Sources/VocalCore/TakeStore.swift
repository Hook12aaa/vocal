import Foundation

public final class TakeStore: Sendable {
    private static let failedPrefix = "failed-"
    private static let takeExtension = "caf"

    private let root: URL

    public init(root: URL) throws {
        self.root = root
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    public func url(of id: TakeID) -> URL {
        root.appendingPathComponent("\(id.rawValue.uuidString).\(Self.takeExtension)")
    }

    public func discard(_ id: TakeID) throws {
        try FileManager.default.removeItem(at: url(of: id))
    }

    public func markFailed(_ id: TakeID) throws {
        let previous = try failedTake()
        let failedURL = failedTakeURL(forTakeAt: url(of: id))
        try FileManager.default.moveItem(at: url(of: id), to: failedURL)
        if let previous, previous.lastPathComponent != failedURL.lastPathComponent {
            try FileManager.default.removeItem(at: previous)
        }
    }

    public func failedTakeURL(forTakeAt url: URL) -> URL {
        root.appendingPathComponent("\(Self.failedPrefix)\(url.lastPathComponent)")
    }

    public func isWritten(_ id: TakeID) -> Bool {
        FileManager.default.fileExists(atPath: url(of: id).path)
    }

    public func isWritten(failedTakeAt url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    public func discardFailedTake(at url: URL) throws {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        guard let failed = try failedTake(),
              failed.resolvingSymlinksInPath() == url.resolvingSymlinksInPath() else {
            throw TakeStoreError.notTheFailedTake(url)
        }
        try FileManager.default.removeItem(at: failed)
    }

    public func failedTake() throws -> URL? {
        try takeFiles().first(where: Self.isFailed)
    }

    public func orphans() throws -> [URL] {
        try takeFiles().filter { !Self.isFailed($0) }.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    public func markOrphansFailedOldestFirst() throws -> Int {
        let dated = try orphans().map { url in
            guard let modified = try url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate else {
                throw TakeStoreError.noModificationDate(url)
            }
            return (url: url, modified: modified)
        }
        for orphan in dated.sorted(by: { $0.modified < $1.modified }) {
            guard let uuid = UUID(uuidString: orphan.url.deletingPathExtension().lastPathComponent) else {
                throw TakeStoreError.unrecognisedTake(orphan.url)
            }
            try markFailed(TakeID(uuid))
        }
        return dated.count
    }

    private func takeFiles() throws -> [URL] {
        try FileManager.default
            .contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == Self.takeExtension }
    }

    private static func isFailed(_ url: URL) -> Bool {
        url.lastPathComponent.hasPrefix(failedPrefix)
    }
}
