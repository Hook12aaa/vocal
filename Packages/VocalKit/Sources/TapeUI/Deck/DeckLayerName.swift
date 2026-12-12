enum DeckLayerName: String, CaseIterable, Sendable {
    case shell, interior, spindle, head, window
    case tapePack = "tape_pack"
    case reelHub = "reel_hub"
    case tapeSpan = "tape_span"
    case tapePath = "tape_path"
    case tapeSlack = "tape_slack"
    case headRec = "head_rec"
    case headRead = "head_read"
    case headError = "head_error"
    case windowShade = "window_shade"
    case lampOff = "lamp_off"
    case lampGlow = "lamp_glow"
    case labelTape = "label_tape"
    case labelTapeTwoLine = "label_tape_2line"

    var isLabel: Bool { self == .labelTape || self == .labelTapeTwoLine }
}
