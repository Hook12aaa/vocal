import Foundation

public enum ExpirySchedule {
    public static let waitWhileNothingIsKept: Duration = .seconds(3600)
    public static let shortestWait: Duration = .seconds(1)

    public static func wait(until next: Date?, now: Date) -> Duration {
        guard let next else { return waitWhileNothingIsKept }
        return max(shortestWait, .seconds(next.timeIntervalSince(now)))
    }
}
