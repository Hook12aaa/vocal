import AVFoundation
import Foundation
import os
import VocalCore

public final class MicRecorder: Recorder, @unchecked Sendable {
    private enum Phase {
        case idle
        case recording(TakeWriter, from: BoundInput, onInterruption: @Sendable (RecorderInterruption) -> Void)
        case stopping(TakeWriter)
        case interrupted(failure: (any Error)?)
    }

    private static let log = Logger.vocal(.recorder)

    private let queue = DispatchQueue(label: "\(VocalLog.subsystem).recorder")
    private let devices: any InputDeviceDirectory
    private let tap: any InputTap
    private var phase = Phase.idle
    private var selection: InputSelection

    public convenience init(input: InputSelection) {
        self.init(tap: EngineInputTap(), devices: CoreAudioDeviceDirectory(), input: input)
    }

    init(tap: any InputTap, devices: any InputDeviceDirectory, input selection: InputSelection) {
        self.selection = selection
        self.devices = devices
        self.tap = tap
        tap.observeConfigurationChanges { [weak self] in
            self?.handleEngineConfigurationChange()
        }
    }

    public func start(writingTo url: URL, onFrame: @escaping @Sendable (SignalFrame) -> Void,
                      onInterruption: @escaping @Sendable (RecorderInterruption) -> Void) async throws {
        try await onQueue {
            try self.begin(writingTo: url, onFrame: onFrame, onInterruption: onInterruption)
        }
    }

    public func selectInput(_ selection: InputSelection) {
        queue.async { self.selection = selection }
    }

    public func stop() async throws {
        try await onQueue { try self.detachForStop() }
        try await onQueue { try self.finishStopBehindQueuedBuffers() }
    }

    private func handleEngineConfigurationChange() {
        queue.async {
            guard case .recording(let writer, let input, let onInterruption) = self.phase else { return }
            self.configurationChanged(writer, from: input, onInterruption: onInterruption)
        }
    }

    private var receiver: @Sendable (AVAudioPCMBuffer) -> Void {
        let queue = self.queue
        return { [weak self] buffer in
            let handedOver = HandedOverBuffer(buffer: buffer)
            queue.async { [weak self] in self?.receive(handedOver.buffer) }
        }
    }

    private func begin(writingTo url: URL, onFrame: @escaping @Sendable (SignalFrame) -> Void,
                       onInterruption: @escaping @Sendable (RecorderInterruption) -> Void) throws {
        guard case .idle = phase else { throw MicRecorderError.alreadyRecording }
        let device = try devices.device(for: selection)
        let bound = BoundInput.chosen(device, for: selection, unitEverPinned: tap.unitEverPinned)
        try tap.attach(bound, deliveringTo: receiver)
        let writer: TakeWriter
        do {
            writer = try TakeWriter(writingTo: url, onFrame: onFrame)
        } catch {
            tap.detach()
            throw error
        }
        phase = .recording(writer, from: bound, onInterruption: onInterruption)
    }

    private func detachForStop() throws {
        switch phase {
        case .idle, .stopping:
            throw MicRecorderError.notRecording
        case .interrupted:
            return
        case .recording(let writer, _, _):
            tap.detach()
            phase = .stopping(writer)
        }
    }

    private func finishStopBehindQueuedBuffers() throws {
        switch phase {
        case .idle:
            throw MicRecorderError.notRecording
        case .interrupted(let failure):
            phase = .idle
            if let failure { throw failure }
        case .recording:
            preconditionFailure("stop's first hop moves a recording take to stopping")
        case .stopping(let writer):
            phase = .idle
            writer.finish()
            if let failure = writer.failure { throw failure }
        }
    }

    private func configurationChanged(_ writer: TakeWriter, from input: BoundInput,
                                      onInterruption: @escaping @Sendable (RecorderInterruption) -> Void) {
        if recovered(writer, from: input, onInterruption: onInterruption) { return }
        interrupt(writer, reporting: .deviceLost, to: onInterruption)
    }

    private func recovered(_ writer: TakeWriter, from input: BoundInput,
                           onInterruption: @escaping @Sendable (RecorderInterruption) -> Void) -> Bool {
        if let continuing = loggingFailure(of: { try devices.inputToContinue(input) }) {
            return continueRecording(writer, on: continuing, onInterruption: onInterruption)
        }
        guard let builtIn = loggingFailure(of: { try devices.builtInInput(replacing: input.device) }) else {
            return false
        }
        let fallback = BoundInput(device: builtIn, pinned: true)
        guard continueRecording(writer, on: fallback, onInterruption: onInterruption) else { return false }
        onInterruption(.switchedToBuiltInMic)
        return true
    }

    private func loggingFailure<Found>(of query: () throws -> Found?) -> Found? {
        do {
            return try query()
        } catch {
            Self.log.error(
                "Querying input devices after a configuration change failed: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    private func continueRecording(_ writer: TakeWriter, on input: BoundInput,
                                   onInterruption: @escaping @Sendable (RecorderInterruption) -> Void) -> Bool {
        do {
            try tap.reattach(input, deliveringTo: receiver)
            phase = .recording(writer, from: input, onInterruption: onInterruption)
            return true
        } catch {
            writer.record(error)
            return false
        }
    }

    private func interrupt(_ writer: TakeWriter, reporting interruption: RecorderInterruption,
                           to onInterruption: @Sendable (RecorderInterruption) -> Void) {
        tap.detach()
        writer.finish()
        phase = .interrupted(failure: writer.failure)
        onInterruption(interruption)
    }

    private func receive(_ buffer: AVAudioPCMBuffer) {
        switch phase {
        case .recording(let writer, _, let onInterruption):
            do {
                try writer.append(buffer)
            } catch {
                writer.record(error)
                interrupt(writer, reporting: .writeFailed, to: onInterruption)
            }
        case .stopping(let writer):
            do {
                try writer.append(buffer)
            } catch {
                writer.record(error)
            }
        case .idle, .interrupted:
            return
        }
    }

    private func onQueue(_ body: @escaping @Sendable () throws -> Void) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            queue.async { continuation.resume(with: Result { try body() }) }
        }
    }
}

private struct HandedOverBuffer: @unchecked Sendable {
    let buffer: AVAudioPCMBuffer
}
