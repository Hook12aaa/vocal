import Foundation

@MainActor
final class TextLanding {
    private static let pasteSettle: Duration = .milliseconds(300)

    private let focus: any FocusTracker
    private let inserter: any TextInserter
    private let permissions: any PermissionChecking
    private let sleep: @Sendable (Duration) async throws -> Void

    private var pasteSettling: Task<Void, any Error>?
    private var landingInProgress: Task<Void, Never>?

    init(focus: any FocusTracker, inserter: any TextInserter, permissions: any PermissionChecking,
         sleep: @escaping @Sendable (Duration) async throws -> Void) {
        self.focus = focus
        self.inserter = inserter
        self.permissions = permissions
        self.sleep = sleep
    }

    func land(_ text: String, words: Int, to target: LandingTarget) async throws -> PillState {
        let previous = landingInProgress
        let current = Task { @MainActor in
            await previous?.value
            return try await self.landOnceSettled(text, words: words, to: target)
        }
        landingInProgress = Task { _ = await current.result }
        return try await current.value
    }

    private func landOnceSettled(_ text: String, words: Int, to target: LandingTarget) async throws -> PillState {
        try await pasteSettled()
        guard permissions.typingGranted else {
            try inserter.copy(text)
            return .jam(.typingAccessOff)
        }
        guard isInFront(target) else {
            try inserter.copy(text)
            return .landed(words: words, typed: false)
        }
        return await type(text, words: words)
    }

    private func pasteSettled() async throws {
        guard let settling = pasteSettling else { return }
        pasteSettling = nil
        try await settling.value
    }

    private func isInFront(_ target: LandingTarget) -> Bool {
        switch target {
        case .recordedFor(let recorded):
            guard let recorded else { return false }
            return focus.frontmost() == recorded
        case .frontmost:
            return focus.frontmost() != nil
        }
    }

    private func type(_ text: String, words: Int) async -> PillState {
        let pasteOutcome: PasteOutcome
        do {
            pasteOutcome = try await inserter.type(text)
        } catch {
            return .jam(.typingAccessOff)
        }
        pasteSettling = Task { [sleep] in try await sleep(Self.pasteSettle) }
        switch pasteOutcome {
        case .taken: return .landed(words: words, typed: true)
        case .ignored: return .missed(words: words)
        }
    }
}
