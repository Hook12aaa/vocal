import VocalCore

public struct GrantedPermissions: Sendable, Equatable {
    public let mic: Bool
    public let typing: Bool

    public init(mic: Bool, typing: Bool) {
        self.mic = mic
        self.typing = typing
    }

    public func newlyGranted(since earlier: GrantedPermissions) -> [Permission] {
        var granted: [Permission] = []
        if mic && !earlier.mic { granted.append(.mic) }
        if typing && !earlier.typing { granted.append(.typing) }
        return granted
    }
}
