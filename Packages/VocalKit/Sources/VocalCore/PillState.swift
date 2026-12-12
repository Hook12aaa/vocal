import Foundation

public enum PillState: Sendable, Equatable {
    case idle
    case starting(take: TakeID)
    case listening(SignalFrame, takeStartedAt: Date, take: TakeID)
    case reading(progress: Double?, take: TakeID?)
    case landed(words: Int, typed: Bool)
    case missed(words: Int)
    case nothingHeard
    case jam(JamReason)
    case notice(Notice, frame: SignalFrame?)
}

extension PillState {
    var wasTyped: Bool {
        if case .landed(_, typed: true) = self { return true }
        return false
    }
}
