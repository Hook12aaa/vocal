public struct JCardPanelActions {
    public let onSelectMic: (String) -> Void
    public let onTurnOnClipboard: () -> Void
    public let onOpenClipboardSettings: () -> Void
    public let onInsert: (String) -> Void
    public let onCopy: (String) -> Void
    public let onAllHistory: () -> Void
    public let onQuit: () -> Void

    public init(onSelectMic: @escaping (String) -> Void, onTurnOnClipboard: @escaping () -> Void,
                onOpenClipboardSettings: @escaping () -> Void, onInsert: @escaping (String) -> Void,
                onCopy: @escaping (String) -> Void, onAllHistory: @escaping () -> Void, onQuit: @escaping () -> Void) {
        self.onSelectMic = onSelectMic
        self.onTurnOnClipboard = onTurnOnClipboard
        self.onOpenClipboardSettings = onOpenClipboardSettings
        self.onInsert = onInsert
        self.onCopy = onCopy
        self.onAllHistory = onAllHistory
        self.onQuit = onQuit
    }
}
