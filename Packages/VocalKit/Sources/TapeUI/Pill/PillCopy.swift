import VocalCore

public enum PillCopy {
    public static func message(for reason: JamReason) -> String {
        switch reason {
        case .micAccessOff: "Vocal can't hear you — tap to fix"
        case .typingAccessOff: "Copied — tap to let Vocal type"
        case .modelMissing: "Setting up — tap to finish"
        case .micUnavailable: "No microphone — tap to choose one"
        case .micDisconnected: "Mic unplugged — tap to try again"
        case .transcriptionFailed: "Couldn't hear that — tap to try again"
        case .storageFailed: "Couldn't save — tap for help"
        }
    }

    public static func message(for notice: Notice) -> String {
        switch notice {
        case .switchedToBuiltInMic: "Switched to MacBook mic"
        }
    }

    public static func landedMessage(words: Int, typed: Bool) -> String {
        guard typed else { return "Copied — press ⌘V to paste" }
        return words == 1 ? "1 word typed" : "\(words) words typed"
    }

    public static let nothingHeardMessage = "Didn't catch anything"

    public static let missedMessage = "Didn't type — click to get it back"

    public static func accessibilityLabel(for presented: PillState, setupProgress: Double?) -> String {
        switch presented {
        case .idle:
            "Vocal — click to start dictating"
        case .starting, .listening:
            "Recording — click to stop"
        case .notice(let notice, _):
            "\(message(for: notice)). Recording — click to stop"
        case .reading:
            "Writing out what you said"
        case .landed(let words, let typed):
            landedMessage(words: words, typed: typed)
        case .missed:
            missedMessage
        case .nothingHeard:
            nothingHeardMessage
        case .jam(let reason):
            if reason == .modelMissing, let setupProgress { SetupCopy.gettingReady(setupProgress) } else { message(for: reason) }
        }
    }
}
