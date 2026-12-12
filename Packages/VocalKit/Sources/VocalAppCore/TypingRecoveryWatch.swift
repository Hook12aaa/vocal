@MainActor
public final class TypingRecoveryWatch {
    public static let delayBeforeHint: Duration = .seconds(5)

    private let sleep: @Sendable (Duration) async throws -> Void
    private let onDue: @MainActor () -> Void
    private var awaitingReturnFromAsk = false
    private var pendingHint: Task<Void, Never>?

    public init(sleep: @escaping @Sendable (Duration) async throws -> Void, onDue: @escaping @MainActor () -> Void) {
        self.sleep = sleep
        self.onDue = onDue
    }

    public func askStarted() {
        awaitingReturnFromAsk = true
    }

    public func returnedToVocal(typingGranted: Bool) {
        guard awaitingReturnFromAsk, !typingGranted else { return }
        cancelPendingHint()
        pendingHint = Task { [weak self, sleep] in
            do {
                try await sleep(Self.delayBeforeHint)
            } catch {
                precondition(error is CancellationError, "typing recovery hint sleep failed: \(error)")
                return
            }
            guard !Task.isCancelled else { return }
            self?.hintDue()
        }
    }

    public func cancelPendingHint() {
        pendingHint?.cancel()
        pendingHint = nil
    }

    public func typingGranted() {
        awaitingReturnFromAsk = false
        cancelPendingHint()
    }

    private func hintDue() {
        pendingHint = nil
        onDue()
    }
}
