import Foundation
import os
import TapeUI
import VocalAppCore
import VocalCore
import VocalEngines

@MainActor
final class ModelLibrary: ObservableObject, ModelReadiness {
    private static let log = Logger.vocal(.model)

    @Published private(set) var download: SetupDownload

    private let store: ModelStore
    private let transcriber: WarmTranscriber

    init(store: ModelStore, transcriber: WarmTranscriber) {
        self.store = store
        self.transcriber = transcriber
        let installed = store.isInstalled()
        download = installed ? .finished : .downloading(0)
        let outcomes = transcriber.outcomes
        Task { [weak self] in
            for await outcome in outcomes {
                self?.loaded(outcome)
            }
        }
        if installed {
            transcriber.load()
        } else {
            startDownload()
        }
    }

    var modelInstalled: Bool { store.isInstalled() }

    func retryDownload() {
        guard download == .stopped else { return }
        download = .downloading(0)
        startDownload()
    }

    private func loaded(_ outcome: WarmTranscriber.LoadOutcome) {
        guard case .failed(let failure) = outcome else { return }
        Self.log.error("Speech model failed to load: \(String(describing: failure), privacy: .public)")
    }

    private func startDownload() {
        let store = store
        let (ticks, tick) = AsyncStream.makeStream(of: Double.self)
        let fetch = Task.detached {
            defer { tick.finish() }
            try await store.download { tick.yield($0) }
        }
        Task {
            do {
                for await fraction in ticks {
                    download = .downloading(try ModelDownloadProgress.checked(fraction))
                }
                try await fetch.value
            } catch {
                fetch.cancel()
                Self.log.error("Speech model download failed: \(String(describing: error), privacy: .public)")
                download = .stopped
                return
            }
            download = .finished
            transcriber.load()
        }
    }
}
