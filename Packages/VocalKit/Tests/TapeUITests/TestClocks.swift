import Foundation
import VocalCore

struct FixedClock: DateProviding {
    let date: Date
    func now() -> Date { date }
}

let parkedSleep: @Sendable (Duration) async throws -> Void = { _ in try await Task.sleep(for: .seconds(3600)) }

final class ManualClock: DateProviding, @unchecked Sendable {
    private let lock = NSLock()
    private var current: Date

    init(_ start: Date) {
        current = start
    }

    func now() -> Date {
        lock.withLock { current }
    }

    func sleep(_ duration: Duration) {
        lock.withLock { current = current.addingTimeInterval(duration / .seconds(1)) }
    }
}
