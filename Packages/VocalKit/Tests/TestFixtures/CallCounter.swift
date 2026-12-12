public actor CallCounter {
    private var count = 0

    public init() {}

    public func increment() {
        count += 1
    }

    public func waitFor(_ target: Int) async throws {
        try await eventually { count >= target }
    }
}
