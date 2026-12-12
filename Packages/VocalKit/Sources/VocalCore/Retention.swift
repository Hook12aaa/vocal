import Foundation

public enum Retention: String, CaseIterable, Sendable {
    case off, oneHour, oneDay, oneWeek

    public var seconds: TimeInterval {
        switch self {
        case .off: 0
        case .oneHour: 3600
        case .oneDay: 86400
        case .oneWeek: 604800
        }
    }
}
