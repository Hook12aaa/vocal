import Foundation
import Testing
import VocalCore
@testable import TapeUI

@MainActor
@Suite struct HistoryRowTests {
    private let now = Date(timeIntervalSince1970: 1_796_550_060)

    private func time(secondsAgo: TimeInterval) -> String {
        HistoryRow.time(of: now.addingTimeInterval(-secondsAgo), now: now, calendar: HistoryBench.utc)
    }

    @Test func todayIsJustTheTime() {
        #expect(time(secondsAgo: 11 * 60) == "09:30")
        #expect(time(secondsAgo: (9 * 60 + 41) * 60) == "00:00")
    }

    @Test func yesterdayIsSaid() {
        #expect(time(secondsAgo: (9 * 60 + 41) * 60 + 1) == "Yesterday 23:59")
        #expect(time(secondsAgo: (15 * 60 + 39) * 60) == "Yesterday 18:02")
    }

    @Test func olderHasTheDayAndMonth() {
        #expect(time(secondsAgo: (46 * 60 + 26) * 60) == "4 Dec 11:15")
    }

    @Test func aNamedAppIsShownByNameAndAMissingOneStaysMissing() {
        let named = HistoryRow(Dictation(id: "1-0", at: now, app: "com.a", text: "t"), now: now, calendar: HistoryBench.utc,
                               appName: { _ in "Alpha" })
        let none = HistoryRow(Dictation(id: "1-1", at: now, app: nil, text: "t"), now: now, calendar: HistoryBench.utc,
                              appName: { _ in "Alpha" })
        #expect(named.app == "Alpha")
        #expect(none.app == nil)
    }
}
