enum ReelDrive: Equatable {
    case still, turning, turningBlurred

    var turns: Bool { self != .still }
    var blurs: Bool { self == .turningBlurred }
}
