import VocalCore
@testable import TapeUI

extension PillCopy {
    static let reasons: [JamReason] = [.micAccessOff, .typingAccessOff, .modelMissing, .micUnavailable, .micDisconnected,
                                       .transcriptionFailed, .storageFailed]

    static var all: [String] {
        reasons.map { message(for: $0) } + [
            message(for: .switchedToBuiltInMic),
            landedMessage(words: 99_999, typed: true),
            landedMessage(words: 1, typed: true),
            landedMessage(words: 24, typed: false),
            missedMessage,
            nothingHeardMessage,
            SetupCopy.gettingReady(1),
        ]
    }
}
