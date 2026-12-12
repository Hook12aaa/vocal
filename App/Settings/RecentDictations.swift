import os
import TapeUI
import VocalAppCore
import VocalCore

@MainActor
final class RecentDictations {
    private static let log = Logger.vocal(.history)

    private let model: JCardPanelModel
    private let dictations: any DictationLog
    private let describer: HistoryRowDescriber
    private let retention: RetentionSetting
    private let latest = LatestOnly()

    init(model: JCardPanelModel, dictations: any DictationLog, describer: HistoryRowDescriber, retention: RetentionSetting) {
        self.model = model
        self.dictations = dictations
        self.describer = describer
        self.retention = retention
    }

    func refresh() {
        model.retention = retention.read()
        Task {
            do {
                guard case .current(let recent) = try await latest.run({ try await dictations.recent() }) else { return }
                model.recent = describer.describe(Array(recent.prefix(JCardPanel.recentShown)))
            } catch {
                Self.log.error("Listing history for the panel failed: \(String(describing: error), privacy: .public)")
            }
        }
    }
}
