@MainActor
final class PermissionPoll {
    private let interval: Duration
    private let onTick: @MainActor () -> Void
    private var ticking: Task<Void, Never>?

    init(every interval: Duration, onTick: @escaping @MainActor () -> Void) {
        self.interval = interval
        self.onTick = onTick
    }

    func start() {
        guard ticking == nil else { return }
        ticking = Task { [interval, onTick] in
            while true {
                do {
                    try await Task.sleep(for: interval, clock: .suspending)
                } catch {
                    precondition(error is CancellationError, "permission poll sleep failed: \(error)")
                    return
                }
                guard !Task.isCancelled else { return }
                onTick()
            }
        }
    }

    func stop() {
        ticking?.cancel()
        ticking = nil
    }
}
