import AppKit
import Combine
import os
import VocalAppCore
import VocalCore

@MainActor
final class HistoryExpiry {
    private static let log = Logger.vocal(.history)

    private let history: DictationHistory
    private let preferences: Preferences
    private let clock: any DateProviding
    private var loop: Task<Void, Never>?
    private var subscriptions: Set<AnyCancellable> = []

    init(history: DictationHistory, preferences: Preferences, clock: any DateProviding) {
        self.history = history
        self.preferences = preferences
        self.clock = clock
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                MainActor.assumeIsolated { self?.start() }
            }
            .store(in: &subscriptions)
    }

    func start() {
        loop?.cancel()
        loop = Task { [weak self] in
            while let wait = await self?.expireAndFindTheNextWait() {
                do {
                    try await Task.sleep(for: wait, clock: .continuous)
                } catch {
                    precondition(error is CancellationError, "history expiry sleep failed: \(error)")
                    return
                }
            }
        }
    }

    func choose(_ retention: Retention) async throws {
        preferences.retentionSetting.write(retention)
        defer { start() }
        try await history.expire()
    }

    private func expireAndFindTheNextWait() async -> Duration {
        do {
            try await history.expire()
        } catch {
            Self.log.error("Expiring history failed: \(String(describing: error), privacy: .public)")
        }
        do {
            return ExpirySchedule.wait(until: try await history.nextExpiryAt(), now: clock.now())
        } catch {
            Self.log.error("Finding the next history expiry failed: \(String(describing: error), privacy: .public)")
            return ExpirySchedule.waitWhileNothingIsKept
        }
    }
}
