import Foundation

@MainActor
final class TakeFiling {
    private let store: TakeStore

    init(store: TakeStore) {
        self.store = store
    }

    func dispose(_ disposal: AudioDisposal, of origin: TakeOrigin, at fileURL: URL) throws {
        switch (origin, disposal) {
        case (.recorded(let id, _), .keep):
            try store.markFailed(id)
        case (.recorded(let id, _), .discard):
            try store.discard(id)
        case (.retried, .discard):
            try store.discardFailedTake(at: fileURL)
        case (.retried, .keep), (_, .untouched):
            break
        }
    }

    func disposalIfWritten(_ id: TakeID) -> AudioDisposal {
        store.isWritten(id) ? .keep : .untouched
    }

    func isWritten(_ id: TakeID) -> Bool {
        store.isWritten(id)
    }

    func isWritten(failedTakeAt fileURL: URL) -> Bool {
        store.isWritten(failedTakeAt: fileURL)
    }

    func markFailed(_ id: TakeID) throws {
        try store.markFailed(id)
    }

    func discard(_ id: TakeID) throws {
        try store.discard(id)
    }
}
