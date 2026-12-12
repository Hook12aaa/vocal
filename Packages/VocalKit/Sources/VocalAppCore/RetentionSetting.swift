import Foundation
import VocalCore

public struct RetentionSetting: @unchecked Sendable {
    static let key = "historyRetention"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public func read() -> Retention {
        guard let stored = defaults.string(forKey: Self.key) else { return .oneDay }
        guard let retention = Retention(rawValue: stored) else {
            preconditionFailure("historyRetention holds a value that is not a retention: \(stored)")
        }
        return retention
    }

    public func write(_ retention: Retention) {
        defaults.set(retention.rawValue, forKey: Self.key)
    }
}
