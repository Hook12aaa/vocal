import Foundation
import os
import VocalCore

@MainActor
public final class HistoryModel: ObservableObject {
    private static let log = Logger.vocal(.history)

    @Published public private(set) var rows: [HistoryRow] = []
    @Published public private(set) var retention: Retention
    @Published public private(set) var changeFailed = false

    private let dictations: any DictationLog
    private let describe: ([Dictation]) -> [HistoryRow]
    private let onCopy: (String) -> Void
    private let onChooseRetention: @MainActor (Retention) async throws -> Void
    private let latest = LatestOnly()

    public init(dictations: any DictationLog, retention: Retention, describe: @escaping ([Dictation]) -> [HistoryRow],
                onCopy: @escaping (String) -> Void, onChooseRetention: @escaping @MainActor (Retention) async throws -> Void) {
        self.dictations = dictations
        self.retention = retention
        self.describe = describe
        self.onCopy = onCopy
        self.onChooseRetention = onChooseRetention
    }

    public func refresh() async {
        do {
            guard case .current(let recent) = try await latest.run({ try await dictations.recent() }) else { return }
            rows = describe(recent)
        } catch {
            Self.log.error("Listing history failed: \(String(describing: error), privacy: .public)")
        }
    }

    public func clearChangeFailure() {
        changeFailed = false
    }

    public func copy(_ row: HistoryRow) {
        onCopy(row.text)
    }

    public func delete(_ row: HistoryRow) async {
        await settle { try await self.dictations.delete(id: row.id) }
    }

    public func deleteAll() async {
        await settle { try await self.dictations.deleteAll() }
    }

    public func choose(_ retention: Retention) async {
        self.retention = retention
        await settle { try await self.onChooseRetention(retention) }
    }

    private func settle(_ change: () async throws -> Void) async {
        do {
            try await change()
            changeFailed = false
        } catch {
            changeFailed = true
        }
        await refresh()
    }
}
