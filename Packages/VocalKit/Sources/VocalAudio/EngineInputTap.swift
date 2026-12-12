import AVFoundation
import CoreAudio

final class EngineInputTap: InputTap {
    private static let tapBufferSize: AVAudioFrameCount = 1_024

    private let engine = AVAudioEngine()
    private(set) var unitEverPinned = false
    private var configurationObserver: (any NSObjectProtocol)?

    init() {
        _ = engine.inputNode
        engine.prepare()
    }

    deinit {
        if let configurationObserver {
            NotificationCenter.default.removeObserver(configurationObserver)
        }
    }

    func observeConfigurationChanges(_ handler: @escaping @Sendable () -> Void) {
        configurationObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil
        ) { _ in
            handler()
        }
    }

    func attach(_ input: BoundInput, deliveringTo receiver: @escaping @Sendable (AVAudioPCMBuffer) -> Void) throws {
        if input.pinned {
            try bind(to: input.device)
            unitEverPinned = true
        }
        try startTap(deliveringTo: receiver)
    }

    func reattach(_ input: BoundInput, deliveringTo receiver: @escaping @Sendable (AVAudioPCMBuffer) -> Void) throws {
        engine.inputNode.removeTap(onBus: 0)
        try attach(input, deliveringTo: receiver)
    }

    func detach() {
        engine.inputNode.removeTap(onBus: 0)
        engine.pause()
    }

    private func bind(to device: AudioDeviceID) throws {
        guard let unit = engine.inputNode.audioUnit else { throw MicRecorderError.noInputDevice }
        var current = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let read = AudioUnitGetProperty(unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0,
                                        &current, &size)
        guard read == noErr else { throw MicRecorderError.inputDeviceSelectionFailed(read) }
        guard current != device else { return }
        engine.stop()
        var chosen = device
        let written = AudioUnitSetProperty(unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0,
                                           &chosen, UInt32(MemoryLayout<AudioDeviceID>.size))
        guard written == noErr else { throw MicRecorderError.inputDeviceSelectionFailed(written) }
    }

    private func startTap(deliveringTo receiver: @escaping @Sendable (AVAudioPCMBuffer) -> Void) throws {
        let node = engine.inputNode
        let format = node.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else { throw MicRecorderError.noInputDevice }
        node.installTap(onBus: 0, bufferSize: Self.tapBufferSize, format: format) { buffer, _ in
            guard buffer.frameLength > 0 else { return }
            receiver(Self.copyOutOfEngine(buffer))
        }
        do {
            try engine.start()
        } catch {
            node.removeTap(onBus: 0)
            throw error
        }
    }

    private static func copyOutOfEngine(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer {
        let copy = AVAudioPCMBuffer(pcmFormat: buffer.format, frameCapacity: buffer.frameLength)!
        copy.frameLength = buffer.frameLength
        let source = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: buffer.audioBufferList))
        let destination = UnsafeMutableAudioBufferListPointer(copy.mutableAudioBufferList)
        for (from, to) in zip(source, destination) {
            to.mData!.copyMemory(from: from.mData!, byteCount: Int(from.mDataByteSize))
        }
        return copy
    }
}
