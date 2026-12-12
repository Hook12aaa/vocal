public actor HeldSleeps {
    public private(set) var requested: [Duration] = []
    private var released = false
    private var waiting: [CheckedContinuation<Void, Never>] = []
    private let requests = CallCounter()

    public init() {}

    public func sleep(_ duration: Duration) async {
        requested.append(duration)
        await requests.increment()
        if released { return }
        await withCheckedContinuation { waiting.append($0) }
    }

    public func waitForRequests(_ count: Int) async throws -> [Duration] {
        try await requests.waitFor(count)
        return requested
    }

    public func release() {
        released = true
        waiting.forEach { $0.resume() }
        waiting.removeAll()
    }
}
