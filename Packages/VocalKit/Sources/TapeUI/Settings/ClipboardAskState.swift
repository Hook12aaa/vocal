import VocalCore

public enum ClipboardAskState: Equatable, Sendable {
    case hidden, turnOn, tryAgain, openSettings

    public init(access: PasteboardAccessState, turnOnTried: Bool) {
        switch access {
        case .allowed: self = .hidden
        case .neverAsked: self = turnOnTried ? .tryAgain : .turnOn
        case .askOrDenied: self = .openSettings
        }
    }
}
