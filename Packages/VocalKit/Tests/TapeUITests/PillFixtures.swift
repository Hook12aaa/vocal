import Foundation
import VocalCore
@testable import TapeUI

extension SignalFrame {
    static func flat(_ level: Double, bands: Double? = nil) -> SignalFrame {
        SignalFrame(level: level, bands: Array(repeating: bands ?? level, count: SignalFrame.bandCount))
    }
}

enum PillFixtures {
    static let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    @MainActor static let labelHold = DictationController.noticeHold

    @MainActor
    static func model() -> PillViewModel {
        PillViewModel(clock: FixedClock(date: start), sleep: parkedSleep, labelHold: labelHold)
    }
}

extension PillViewModel {
    func listen(_ frame: SignalFrame, times: Int, take: TakeID) {
        for _ in 0..<times {
            apply(.listening(frame, takeStartedAt: PillFixtures.start, take: take))
        }
    }
}
