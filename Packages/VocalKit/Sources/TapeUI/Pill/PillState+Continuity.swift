import VocalCore

extension PillState {
    func continues(into new: PillState) -> Bool {
        switch (self, new) {
        case (.listening(_, _, let a), .listening(_, _, let b)): a == b
        case (.reading, .reading): true
        case (.notice(let a, _), .notice(let b, _)): a == b
        default: self == new
        }
    }

    func keepsRecording(_ take: TakeID) -> Bool {
        switch self {
        case .starting(let other), .listening(_, _, let other): other == take
        case .notice: true
        default: false
        }
    }
}
