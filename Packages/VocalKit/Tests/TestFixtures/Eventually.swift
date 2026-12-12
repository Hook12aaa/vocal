public let eventuallyFailsInsteadOfHangingAfter = Duration.seconds(5)

public func eventually(isolation: isolated (any Actor)? = #isolation, _ condition: () async -> Bool) async throws {
    let deadline = ContinuousClock.now + eventuallyFailsInsteadOfHangingAfter
    while !(await condition()) {
        guard ContinuousClock.now < deadline else { throw TimedOut() }
        try await Task.sleep(for: .milliseconds(1))
    }
}
