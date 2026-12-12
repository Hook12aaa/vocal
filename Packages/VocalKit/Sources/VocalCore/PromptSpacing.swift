public struct PromptSpacing: Sendable {
    public static let typing = Duration.seconds(3)

    private let spacing: Duration
    private var lastAllowed: ContinuousClock.Instant?

    public init(spacing: Duration = PromptSpacing.typing) {
        self.spacing = spacing
    }

    public mutating func allows(at now: ContinuousClock.Instant) -> Bool {
        if let lastAllowed, now - lastAllowed < spacing { return false }
        lastAllowed = now
        return true
    }
}
