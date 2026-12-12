@MainActor
public final class LatestOnly {
    private var generation = 0

    public init() {}

    public func run<T>(_ fetch: () async throws -> T) async throws -> Latest<T> {
        generation += 1
        let mine = generation
        let fetched = try await fetch()
        return mine == generation ? .current(fetched) : .superseded
    }
}
