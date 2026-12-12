import Foundation
import os
import Testing
import VocalCore
@testable import VocalEngines

private struct LoadFailed: Error, Equatable {}

private struct EchoTranscriber: Transcriber {
    func transcribe(fileURL: URL, progress: @escaping @Sendable (Double?) -> Void) async throws -> String {
        "echo"
    }
}

private final class ScriptedLoader: Sendable {
    private let attempts = OSAllocatedUnfairLock(initialState: 0)
    private let failingAttempts: Set<Int>

    init(failingAttempts: Set<Int>) {
        self.failingAttempts = failingAttempts
    }

    var count: Int { attempts.withLock { $0 } }

    func load() async throws -> any Transcriber {
        let attempt = attempts.withLock { count in
            count += 1
            return count
        }
        if failingAttempts.contains(attempt) { throw LoadFailed() }
        return EchoTranscriber()
    }
}

private let take = URL(fileURLWithPath: "/dev/null")

private func nextOutcome(_ transcriber: WarmTranscriber) async throws -> WarmTranscriber.LoadOutcome {
    var iterator = transcriber.outcomes.makeAsyncIterator()
    return try #require(await iterator.next())
}

private func isLoadFailure(_ outcome: WarmTranscriber.LoadOutcome) -> Bool {
    guard case .failed(let error) = outcome else { return false }
    return error is LoadFailed
}

private func isLoaded(_ outcome: WarmTranscriber.LoadOutcome) -> Bool {
    guard case .loaded = outcome else { return false }
    return true
}

@Suite struct WarmTranscriberTests {
    @Test func withNothingLoadedTheModelIsMissing() async {
        let transcriber = WarmTranscriber(load: ScriptedLoader(failingAttempts: []).load)

        await #expect(throws: TranscriberError.modelMissing) {
            try await transcriber.transcribe(fileURL: take) { _ in }
        }
    }

    @Test func aLoadedModelIsLoadedOnceAndTranscribes() async throws {
        let loader = ScriptedLoader(failingAttempts: [])
        let transcriber = WarmTranscriber(load: loader.load)

        transcriber.load()
        let first = try await transcriber.transcribe(fileURL: take) { _ in }
        let second = try await transcriber.transcribe(fileURL: take) { _ in }

        #expect(first == "echo")
        #expect(second == first)
        #expect(loader.count == 1)
    }

    @Test func aFailedLoadIsReportedAtOnce() async throws {
        let transcriber = WarmTranscriber(load: ScriptedLoader(failingAttempts: [1]).load)

        transcriber.load()

        #expect(isLoadFailure(try await nextOutcome(transcriber)))
    }

    @Test func aFailedLoadIsRetriedByTheNextTranscription() async throws {
        let loader = ScriptedLoader(failingAttempts: [1])
        let transcriber = WarmTranscriber(load: loader.load)

        transcriber.load()
        #expect(isLoadFailure(try await nextOutcome(transcriber)))
        let text = try await transcriber.transcribe(fileURL: take) { _ in }

        #expect(text == "echo")
        #expect(loader.count == 2)
    }

    @Test func loadingAgainReloadsIt() async throws {
        let loader = ScriptedLoader(failingAttempts: [1])
        let transcriber = WarmTranscriber(load: loader.load)

        transcriber.load()
        #expect(isLoadFailure(try await nextOutcome(transcriber)))
        transcriber.load()
        let outcome = try await nextOutcome(transcriber)

        #expect(isLoaded(outcome))
        #expect(loader.count == 2)
    }
}
