import Foundation

@MainActor
final class NoticeHold {
    private struct Shown {
        let token: UUID
        let notice: Notice
        let take: TakeID
    }

    private let duration: Duration
    private let sleep: @Sendable (Duration) async throws -> Void
    private var shown: Shown?

    init(lasting duration: Duration, sleep: @escaping @Sendable (Duration) async throws -> Void) {
        self.duration = duration
        self.sleep = sleep
    }

    func notice(over take: TakeID) -> Notice? {
        guard let shown, shown.take == take else { return nil }
        return shown.notice
    }

    func show(_ notice: Notice, over take: TakeID, until ended: @escaping @MainActor () -> Void) {
        let token = UUID()
        shown = Shown(token: token, notice: notice, take: take)
        Task { [sleep, duration] in
            do {
                try await sleep(duration)
            } catch {
                precondition(error is CancellationError, "notice hold sleep failed: \(error)")
            }
            held(token, then: ended)
        }
    }

    private func held(_ token: UUID, then ended: @MainActor () -> Void) {
        guard shown?.token == token else { return }
        shown = nil
        ended()
    }
}
