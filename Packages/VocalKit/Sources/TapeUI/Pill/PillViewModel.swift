import Combine
import SwiftUI
import VocalCore

@MainActor
public final class PillViewModel: ObservableObject {
    private static let analyzerFramesPerSecond = 60.0
    public static let frameInterval = 1.0 / analyzerFramesPerSecond

    @Published public private(set) var state: PillState = .idle
    @Published public private(set) var presented: PillState = .idle
    @Published public var pendingCount = 0 {
        didSet { cutTakes.keepTakesStillQueued(pendingCount) }
    }
    public private(set) var motion = TapeMotion()
    @Published public var resting: PillState = .idle {
        didSet { if labelFaded { presented = resting } }
    }
    @Published public var setupProgress: Double? {
        didSet {
            if let setupProgress { precondition((0...1).contains(setupProgress), "setup progress out of range: \(setupProgress)") }
        }
    }

    private var cutTakes = CutTakeHistory()
    private var shown = CutTake.unrecorded
    private var live: (take: TakeID, frame: SignalFrame?)?
    private var stateEnteredAt: Date
    private var labelFaded = false
    private var reversals = 0
    private let labels = LabelLayoutCache()
    private(set) var hold: Task<Void, Never>?
    private let clock: any DateProviding
    private let sleep: @Sendable (Duration) async throws -> Void
    private let labelHold: Duration

    public init(clock: any DateProviding, sleep: @escaping @Sendable (Duration) async throws -> Void, labelHold: Duration) {
        self.clock = clock
        self.sleep = sleep
        self.labelHold = labelHold
        stateEnteredAt = clock.now()
    }

    public func apply(_ newState: PillState) {
        archiveCutTakeIfRecordingEnded(newState)
        followTape(into: newState)
        enter(newState)
    }

    private func archiveCutTakeIfRecordingEnded(_ newState: PillState) {
        guard let live, !newState.keepsRecording(live.take) else { return }
        cutTakes.store(CutTake(cutting: motion), as: live.take, queued: pendingCount)
        self.live = nil
    }

    private func followTape(into newState: PillState) {
        switch newState {
        case .starting(let take):
            beginRecording(take)
        case .listening(let frame, _, let take):
            beginRecording(take)
            live = (take, frame)
            advance(frame)
        case .reading(_, let take):
            shown = cutTakes.take(for: take)
        case .landed, .missed, .nothingHeard:
            switch state {
            case .reading:
                break
            case _ where state.continues(into: newState):
                break
            default:
                shown = .unrecorded
            }
        case .notice(_, let frame):
            if let frame, let recording = live {
                live = (recording.take, frame)
                advance(frame)
            }
        case .idle, .jam:
            break
        }
    }

    private func enter(_ newState: PillState) {
        let entering = !state.continues(into: newState)
        if entering {
            stateEnteredAt = clock.now()
            labelFaded = false
        }
        state = newState
        presented = labelFaded ? resting : newState
        if entering { scheduleHold() }
    }

    private func scheduleHold() {
        hold?.cancel()
        hold = nil
        switch state {
        case .landed, .nothingHeard: break
        default: return
        }
        let sleep = self.sleep
        let labelHold = self.labelHold
        hold = Task { [weak self] in
            do {
                try await sleep(labelHold)
                guard !Task.isCancelled, let self else { return }
                self.labelFaded = true
                self.presented = self.resting
            } catch {
                precondition(error is CancellationError, "label hold sleep failed: \(error)")
            }
        }
    }

    public var accessibilityLabel: String {
        PillCopy.accessibilityLabel(for: presented, setupProgress: setupProgress)
    }

    private func advance(_ frame: SignalFrame) {
        let side = motion.side
        motion.advance(frame, dt: Self.frameInterval)
        if motion.side != side { reversals += 1 }
    }

    private func beginRecording(_ take: TakeID) {
        guard live?.take != take else { return }
        live = (take, nil)
        motion = TapeMotion()
    }

    var isTimeDriven: Bool {
        switch presented {
        case .reading(nil, _): true
        default: false
        }
    }

    func face(at date: Date, reduceMotion: Bool) -> PillFace {
        PillFaceBuilder(presented: presented, liveMotion: motion, liveLevel: live?.frame?.level, shown: shown,
                        queued: pendingCount, setupProgress: setupProgress, reversals: reversals,
                        stateEnteredAt: stateEnteredAt, labels: labels)
            .face(at: date, reduceMotion: reduceMotion)
    }
}
