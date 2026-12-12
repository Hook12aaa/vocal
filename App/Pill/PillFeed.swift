import Combine
import TapeUI
import VocalCore

@MainActor
final class PillFeed {
    private var subscriptions: Set<AnyCancellable> = []

    init(pill: PillViewModel, controller: DictationController, library: ModelLibrary) {
        controller.$pendingCount
            .sink { count in MainActor.assumeIsolated { pill.pendingCount = count } }
            .store(in: &subscriptions)
        controller.$state
            .sink { state in MainActor.assumeIsolated { pill.apply(state) } }
            .store(in: &subscriptions)
        controller.$resting
            .sink { resting in MainActor.assumeIsolated { pill.resting = resting } }
            .store(in: &subscriptions)
        library.$download
            .sink { download in
                MainActor.assumeIsolated {
                    switch download {
                    case .downloading(let fraction):
                        pill.setupProgress = fraction
                    case .finished:
                        pill.setupProgress = nil
                        controller.setupFinished()
                    case .stopped:
                        pill.setupProgress = nil
                    }
                }
            }
            .store(in: &subscriptions)
    }
}
