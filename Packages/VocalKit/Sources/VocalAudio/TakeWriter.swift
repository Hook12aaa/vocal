import AVFoundation
import VocalCore

final class TakeWriter {
    static let format = AVAudioFormat(
        commonFormat: .pcmFormatFloat32, sampleRate: 16_000, channels: 1, interleaved: false)!
    private static let conversionChunk: AVAudioFrameCount = 4_096

    private(set) var failure: (any Error)?
    private let onFrame: @Sendable (SignalFrame) -> Void
    private var file: AVAudioFile?
    private var converter: AVAudioConverter?
    private var analyzer = SignalAnalyzer(sampleRate: TakeWriter.format.sampleRate)

    init(writingTo url: URL, onFrame: @escaping @Sendable (SignalFrame) -> Void) throws {
        file = try AVAudioFile(forWriting: url, settings: Self.format.settings,
                               commonFormat: .pcmFormatFloat32, interleaved: false)
        self.onFrame = onFrame
    }

    func record(_ error: any Error) {
        if failure == nil { failure = error }
    }

    func append(_ buffer: AVAudioPCMBuffer) throws {
        guard failure == nil else { return }
        if let converter, converter.inputFormat != buffer.format {
            try drain(converter)
            self.converter = nil
        }
        let converter = try self.converter ?? makeDownmixingConverter(from: buffer.format)
        self.converter = converter
        try convert(with: converter, supplying: buffer)
    }

    func finish() {
        if failure == nil, let converter {
            do {
                try drain(converter)
            } catch {
                record(error)
            }
        }
        converter = nil
        file = nil
    }

    private func makeDownmixingConverter(from format: AVAudioFormat) throws -> AVAudioConverter {
        guard let converter = AVAudioConverter(from: format, to: Self.format) else {
            throw MicRecorderError.conversionFailed
        }
        converter.downmix = true
        return converter
    }

    private func drain(_ converter: AVAudioConverter) throws {
        try convert(with: converter, supplying: nil)
    }

    private func convert(with converter: AVAudioConverter, supplying input: AVAudioPCMBuffer?) throws {
        let pending = SynchronouslyTakenInput(buffer: input)
        let draining = input == nil
        while true {
            let output = AVAudioPCMBuffer(pcmFormat: Self.format, frameCapacity: Self.conversionChunk)!
            var conversionError: NSError?
            let status = converter.convert(to: output, error: &conversionError) { _, inputStatus in
                if let buffer = pending.take() {
                    inputStatus.pointee = .haveData
                    return buffer
                }
                inputStatus.pointee = draining ? .endOfStream : .noDataNow
                return nil
            }
            if status == .error {
                throw conversionError ?? MicRecorderError.conversionFailed
            }
            if output.frameLength > 0 {
                try write(output)
            }
            if status != .haveData { return }
        }
    }

    private func write(_ converted: AVAudioPCMBuffer) throws {
        guard let file else { throw MicRecorderError.notRecording }
        try file.write(from: converted)
        let samples = Array(UnsafeBufferPointer(start: converted.floatChannelData![0], count: Int(converted.frameLength)))
        for frame in analyzer.push(samples) {
            onFrame(frame)
        }
    }
}

private final class SynchronouslyTakenInput: @unchecked Sendable {
    private var buffer: AVAudioPCMBuffer?

    init(buffer: AVAudioPCMBuffer?) {
        self.buffer = buffer
    }

    func take() -> AVAudioPCMBuffer? {
        defer { buffer = nil }
        return buffer
    }
}
