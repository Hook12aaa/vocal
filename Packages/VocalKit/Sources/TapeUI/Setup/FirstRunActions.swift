public struct FirstRunActions {
    public let onAllowMic: () -> Void
    public let onAllowTyping: () -> Void
    public let onRetryDownload: () -> Void

    public init(onAllowMic: @escaping () -> Void, onAllowTyping: @escaping () -> Void, onRetryDownload: @escaping () -> Void) {
        self.onAllowMic = onAllowMic
        self.onAllowTyping = onAllowTyping
        self.onRetryDownload = onRetryDownload
    }
}
