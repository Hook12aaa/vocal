import Carbon.HIToolbox
import VocalCore

public struct SecureEventInput: SecureInputProbe {
    public init() {}

    public func isActive() -> Bool {
        IsSecureEventInputEnabled()
    }
}
