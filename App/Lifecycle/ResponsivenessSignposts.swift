import Combine
import os
import VocalAppCore
import VocalCore

@MainActor
final class ResponsivenessSignposts {
    private nonisolated static let signposter = OSSignposter(subsystem: VocalLog.subsystem, category: LogCategory.perf.rawValue)

    private var launching: OSSignpostIntervalState?
    private var clickToListening: OSSignpostIntervalState?
    private var firstStopToNextOutcome: OSSignpostIntervalState?
    private var subscriptions: Set<AnyCancellable> = []

    init() {
        launching = Self.signposter.beginInterval("launch to pill visible")
    }

    nonisolated static func interval(_ name: StaticString, around work: () -> Void) {
        let state = signposter.beginInterval(name)
        work()
        signposter.endInterval(name, state)
    }

    func follow(_ controller: DictationController) {
        controller.$state
            .sink { [weak self] state in
                MainActor.assumeIsolated { self?.measure(state) }
            }
            .store(in: &subscriptions)
    }

    func endLaunch(_ outcome: StaticString) {
        guard let launching else { return }
        self.launching = nil
        Self.signposter.endInterval("launch to pill visible", launching, "\(outcome, privacy: .public)")
    }

    func toggling(whileRecording recording: Bool) {
        if recording {
            if firstStopToNextOutcome == nil { firstStopToNextOutcome = Self.signposter.beginInterval("stop to typed") }
        } else if clickToListening == nil {
            clickToListening = Self.signposter.beginInterval("click to listening")
        }
    }

    private func measure(_ state: PillState) {
        if let interval = clickToListening, let outcome = SignpostOutcome.clickToListening(after: state) {
            Self.signposter.endInterval("click to listening", interval, "\(outcome, privacy: .public)")
            clickToListening = nil
        }
        if let interval = firstStopToNextOutcome, let outcome = SignpostOutcome.stopToTyped(after: state) {
            Self.signposter.endInterval("stop to typed", interval, "\(outcome, privacy: .public)")
            firstStopToNextOutcome = nil
        }
    }
}
