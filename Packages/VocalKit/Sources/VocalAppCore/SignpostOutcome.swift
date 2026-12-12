import VocalCore

public enum SignpostOutcome {
    public static func clickToListening(after state: PillState) -> String? {
        switch state {
        case .starting: nil
        case .listening: "listening"
        case .idle, .notice, .reading, .landed, .missed, .nothingHeard, .jam: "did not start"
        }
    }

    public static func stopToTyped(after state: PillState) -> String? {
        switch state {
        case .landed(_, typed: true): "typed"
        case .landed(_, typed: false): "copied"
        case .missed: "missed"
        case .nothingHeard, .jam, .idle, .notice: "nothing typed"
        case .starting, .listening, .reading: nil
        }
    }
}
