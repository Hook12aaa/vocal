import VocalCore

public enum JamAction: Sendable, Equatable {
    case askForMic, askForTyping, showFirstRun, showPanel, retryFailedTake, revealTakes

    public init(_ reason: JamReason) {
        switch reason {
        case .micAccessOff: self = .askForMic
        case .typingAccessOff: self = .askForTyping
        case .modelMissing: self = .showFirstRun
        case .micUnavailable: self = .showPanel
        case .transcriptionFailed, .micDisconnected: self = .retryFailedTake
        case .storageFailed: self = .revealTakes
        }
    }
}
