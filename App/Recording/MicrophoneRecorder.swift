import AVFoundation
import Foundation
import os
import VocalAudio
import VocalCore

final class MicrophoneRecorder: Recorder {
    private struct State {
        var selection: InputSelection
        var recorder: MicRecorder?
    }

    private let state: OSAllocatedUnfairLock<State>

    init(input: InputSelection) {
        state = OSAllocatedUnfairLock(initialState: State(selection: input, recorder: nil))
    }

    func prepareIfGranted() {
        guard AVCaptureDevice.authorizationStatus(for: .audio) == .authorized else { return }
        _ = recorderCreatedOnFirstUse()
    }

    func selectInput(_ selection: InputSelection) {
        state.withLock { state in
            state.selection = selection
            state.recorder?.selectInput(selection)
        }
    }

    func start(writingTo url: URL, onFrame: @escaping @Sendable (SignalFrame) -> Void,
               onInterruption: @escaping @Sendable (RecorderInterruption) -> Void) async throws {
        try await recorderCreatedOnFirstUse().start(writingTo: url, onFrame: onFrame, onInterruption: onInterruption)
    }

    func stop() async throws {
        guard let recorder = state.withLock({ $0.recorder }) else { throw MicRecorderError.notRecording }
        try await recorder.stop()
    }

    private func recorderCreatedOnFirstUse() -> MicRecorder {
        state.withLock { state in
            if let recorder = state.recorder { return recorder }
            let recorder = MicRecorder(input: state.selection)
            state.recorder = recorder
            return recorder
        }
    }
}
