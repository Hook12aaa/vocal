import VocalCore
import VocalSystem

@MainActor
final class TypingPrompt {
    private let permissions: SystemPermissions
    private var spacingSharedByEveryAsk = PromptSpacing()

    init(permissions: SystemPermissions) {
        self.permissions = permissions
    }

    func askUnlessTooSoon() -> Bool {
        guard spacingSharedByEveryAsk.allows(at: .now) else { return false }
        permissions.askForTyping()
        return true
    }
}
