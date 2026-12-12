import Foundation
import os
import VocalCore

public final class WarmTranscriber: Transcriber {
    public enum LoadOutcome: Sendable {
        case loaded
        case failed(any Error)
    }

    private struct State {
        var requested = false
        var loading: Task<any Transcriber, any Error>?
    }

    public let outcomes: AsyncStream<LoadOutcome>
    private let reportOutcome: AsyncStream<LoadOutcome>.Continuation
    private let loader: @Sendable () async throws -> any Transcriber
    private let state = OSAllocatedUnfairLock(initialState: State())

    public convenience init(store: ModelStore) {
        self.init(load: { try await store.makeTranscriber() })
    }

    init(load: @escaping @Sendable () async throws -> any Transcriber) {
        loader = load
        (outcomes, reportOutcome) = AsyncStream.makeStream(of: LoadOutcome.self)
    }

    deinit {
        reportOutcome.finish()
    }

    public func load() {
        state.withLock { state in
            state.requested = true
            state.loading = startLoading()
        }
    }

    public func transcribe(fileURL: URL, progress: @escaping @Sendable (Double?) -> Void) async throws -> String {
        let loading = try state.withLock { state in
            guard state.requested else { throw TranscriberError.modelMissing }
            if let loading = state.loading { return loading }
            let loading = startLoading()
            state.loading = loading
            return loading
        }
        return try await loading.value.transcribe(fileURL: fileURL, progress: progress)
    }

    private func startLoading() -> Task<any Transcriber, any Error> {
        let loader = loader
        let loading = Task { try await loader() }
        Task { [state, reportOutcome] in
            switch await loading.result {
            case .success:
                reportOutcome.yield(.loaded)
            case .failure(let error):
                state.withLock { state in
                    if state.loading == loading { state.loading = nil }
                }
                reportOutcome.yield(.failed(error))
            }
        }
        return loading
    }
}
