enum LandingTarget: Sendable {
    case recordedFor(FocusTarget?)
    case frontmost

    var jamWhenLandingThrows: JamReason {
        switch self {
        case .recordedFor: .transcriptionFailed
        case .frontmost: .typingAccessOff
        }
    }
}
