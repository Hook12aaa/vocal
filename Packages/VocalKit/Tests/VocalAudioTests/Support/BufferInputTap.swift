import AVFoundation
@testable import VocalAudio

final class BufferInputTap: InputTap, @unchecked Sendable {
    private let buffers: [AVAudioPCMBuffer]
    private let afterReattach: [AVAudioPCMBuffer]
    private var buffersAttached = false
    private var configurationChanged: (@Sendable () -> Void)?
    private(set) var boundInputs: [BoundInput] = []
    var onDetach: (@Sendable (BufferInputTap) -> Void)?
    let unitEverPinned = false

    init(buffers: [AVAudioPCMBuffer], afterReattach: [AVAudioPCMBuffer] = []) {
        self.buffers = buffers
        self.afterReattach = afterReattach
    }

    func observeConfigurationChanges(_ handler: @escaping @Sendable () -> Void) {
        configurationChanged = handler
    }

    func simulateConfigurationChange() {
        guard let configurationChanged else { preconditionFailure("no recorder observes this tap") }
        configurationChanged()
    }

    func attach(_ input: BoundInput, deliveringTo receiver: @escaping @Sendable (AVAudioPCMBuffer) -> Void) throws {
        guard !buffersAttached else { throw MicRecorderError.alreadyRecording }
        boundInputs.append(input)
        buffersAttached = true
        buffers.forEach(receiver)
    }

    func reattach(_ input: BoundInput, deliveringTo receiver: @escaping @Sendable (AVAudioPCMBuffer) -> Void) throws {
        boundInputs.append(input)
        afterReattach.forEach(receiver)
        buffersAttached = true
    }

    func detach() {
        buffersAttached = false
        onDetach?(self)
    }
}
