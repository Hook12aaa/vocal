enum TakeOrigin: Sendable {
    case recorded(TakeID, finalised: Task<RecorderOutcome, Never>)
    case retried
}
