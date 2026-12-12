import Foundation
import VocalCore

public struct HistoryRow: Identifiable, Equatable, Sendable {
    public let id: String
    public let time: String
    public let app: String?
    public let text: String

    public init(id: String, time: String, app: String?, text: String) {
        self.id = id
        self.time = time
        self.app = app
        self.text = text
    }

    public init(_ dictation: Dictation, now: Date, calendar: Calendar, appName: (String) -> String) {
        self.init(id: dictation.id, time: Self.time(of: dictation.at, now: now, calendar: calendar),
                  app: dictation.app.map(appName), text: dictation.text)
    }

    public static func time(of date: Date, now: Date, calendar: Calendar) -> String {
        let clock = format("HH:mm", date, calendar)
        if calendar.isDate(date, inSameDayAs: now) {
            return clock
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return "Yesterday \(clock)"
        }
        return format("d MMM HH:mm", date, calendar)
    }

    private static func format(_ pattern: String, _ date: Date, _ calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }
}
