import Foundation
import Testing
import VocalCore
@testable import TapeUI

@MainActor
final class HistoryBench {
    static let startOfTwoDaysAgo = Date(timeIntervalSince1970: 1_796_382_900)

    let clock = ManualClock(startOfTwoDaysAgo)
    let dictations = FakeDictationLog()
    let retention: Retention
    private(set) var copied: [String] = []
    private(set) var chosen: [Retention] = []
    private var kept = 0
    var choosingFails = false

    init(retention: Retention) {
        self.retention = retention
    }

    static var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        guard let zone = TimeZone(identifier: "UTC") else { preconditionFailure("UTC is always a known time zone") }
        calendar.timeZone = zone
        return calendar
    }

    func model() -> HistoryModel {
        let clock = clock
        let names = ["com.apple.TextEdit": "TextEdit", "com.tinyspeck.slackmacgap": "Slack"]
        return HistoryModel(
            dictations: dictations, retention: retention,
            describe: { dictations in
                let now = clock.now()
                return dictations.map { dictation in HistoryRow(dictation, now: now, calendar: Self.utc, appName: { names[$0] ?? $0 }) }
            },
            onCopy: { [weak self] in self?.copied.append($0) },
            onChooseRetention: { [weak self] retention in
                guard let self else { return }
                self.chosen.append(retention)
                if self.choosingFails { throw CocoaError(.fileWriteNoPermission) }
            })
    }

    func keep(_ text: String, app: String?) async {
        kept += 1
        await dictations.keep(Dictation(id: "\(kept)", at: clock.now(), app: app, text: text))
    }

    func keepThree() async {
        await keep("Dear Sam,\nthe tape is in the post.", app: "com.apple.TextEdit")
        clock.sleep(.seconds(30 * 3600 + 47 * 60))
        await keep("no app was in front for this one", app: nil)
        clock.sleep(.seconds(15 * 3600 + 28 * 60))
        await keep("Ship it 🚀 today", app: "com.tinyspeck.slackmacgap")
        clock.sleep(.seconds(11 * 60))
    }
}
