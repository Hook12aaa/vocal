import Testing
@testable import TapeUI

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct LatestOnlyTests {
    @Test func anEarlierFetchThatFinishesLastIsSuperseded() async throws {
        let latest = LatestOnly()
        var earlier: CheckedContinuation<Int, Never>?
        var later: CheckedContinuation<Int, Never>?
        var outcomes: [String: Latest<Int>] = [:]

        let first = Task { outcomes["earlier"] = try await latest.run { await withCheckedContinuation { earlier = $0 } } }
        while earlier == nil { await Task.yield() }
        let second = Task { outcomes["later"] = try await latest.run { await withCheckedContinuation { later = $0 } } }
        while later == nil { await Task.yield() }

        later?.resume(returning: 2)
        try await second.value
        earlier?.resume(returning: 1)
        try await first.value

        guard case .current(2) = outcomes["later"], case .superseded = outcomes["earlier"] else {
            Issue.record("expected later current and earlier superseded, got \(outcomes)")
            return
        }
    }
}
