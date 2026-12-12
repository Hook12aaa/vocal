import Foundation
import TapeUI
import VocalCore

struct HistoryRowDescriber {
    let clock: any DateProviding
    let calendar: Calendar
    let appName: (String) -> String

    func describe(_ dictations: [Dictation]) -> [HistoryRow] {
        let now = clock.now()
        return dictations.map { HistoryRow($0, now: now, calendar: calendar, appName: appName) }
    }
}
