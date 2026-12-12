import Accelerate
import Foundation
import VocalCore

public struct SignalAnalyzer {
    static let bandReferenceDB = 27.394831021586477
    static let dynamicRangeDB = 60.0
    static let lowestBandHz = 80.0
    static let highestBandHz = 7600.0

    struct RawFrame {
        let rms: Double
        let bandMagnitudes: [Double]
    }

    private let hop: Int
    private let window: Int
    private let hann: [Float]
    private let binRanges: [Range<Int>]
    private let firstBin: Int
    private let binCount: Int
    private let cosineTable: [Float]
    private let sineTable: [Float]
    private var buffer: [Float] = []
    private var consumed = 0

    public init(sampleRate: Double = 16_000, fps: Int = 60) {
        let hop = Int(sampleRate) / fps
        let window = hop * 2
        self.hop = hop
        self.window = window
        hann = (0..<window).map { Float(0.5 - 0.5 * cos(2 * Double.pi * Double($0) / Double(window - 1))) }

        let edges = Self.geometricEdges(count: SignalFrame.bandCount + 1)
        let binHz = sampleRate / Double(window)
        let spectrumBins = window / 2 + 1
        binRanges = (0..<SignalFrame.bandCount).map { band in
            let members = (0..<spectrumBins).filter {
                let frequency = Double($0) * binHz
                return frequency >= edges[band] && frequency < edges[band + 1]
            }
            return members.isEmpty ? 0..<0 : members.first!..<(members.last! + 1)
        }
        let used = binRanges.filter { !$0.isEmpty }
        firstBin = used.map(\.lowerBound).min()!
        binCount = used.map(\.upperBound).max()! - firstBin

        var cosines = [Float](repeating: 0, count: window * binCount)
        var sines = [Float](repeating: 0, count: window * binCount)
        for sample in 0..<window {
            for column in 0..<binCount {
                let phase = 2 * Double.pi * Double(((firstBin + column) * sample) % window) / Double(window)
                cosines[sample * binCount + column] = Float(cos(phase))
                sines[sample * binCount + column] = Float(-sin(phase))
            }
        }
        cosineTable = cosines
        sineTable = sines
    }

    public mutating func push(_ samples: [Float]) -> [SignalFrame] {
        pushRaw(samples).map { raw in
            let level = Self.normalised(Self.decibels(of: raw.rms), reference: 0)
            let bands = raw.bandMagnitudes.map {
                Self.normalised(Self.decibels(of: $0), reference: Self.bandReferenceDB)
            }
            return SignalFrame(level: level, bands: bands)
        }
    }

    mutating func pushRaw(_ samples: [Float]) -> [RawFrame] {
        buffer.append(contentsOf: samples)
        var frames: [RawFrame] = []
        while buffer.count - consumed >= window {
            frames.append(rawFrame(at: consumed))
            consumed += hop
        }
        if consumed >= buffer.count / 2 {
            buffer.removeFirst(consumed)
            consumed = 0
        }
        return frames
    }

    private func rawFrame(at start: Int) -> RawFrame {
        var rms: Float = 0
        var windowed = [Float](repeating: 0, count: window)
        buffer.withUnsafeBufferPointer { samples in
            let frame = samples.baseAddress! + start
            vDSP_rmsqv(frame, 1, &rms, vDSP_Length(window))
            vDSP_vmul(frame, 1, hann, 1, &windowed, 1, vDSP_Length(window))
        }
        var real = [Float](repeating: 0, count: binCount)
        var imaginary = [Float](repeating: 0, count: binCount)
        vDSP_mmul(windowed, 1, cosineTable, 1, &real, 1, 1, vDSP_Length(binCount), vDSP_Length(window))
        vDSP_mmul(windowed, 1, sineTable, 1, &imaginary, 1, 1, vDSP_Length(binCount), vDSP_Length(window))

        let magnitudes = zip(real, imaginary).map { Double($0 * $0 + $1 * $1).squareRoot() }
        let bands = binRanges.map { range -> Double in
            guard !range.isEmpty else { return 0 }
            let slice = magnitudes[(range.lowerBound - firstBin)..<(range.upperBound - firstBin)]
            return slice.reduce(0, +) / Double(slice.count)
        }
        return RawFrame(rms: Double(rms), bandMagnitudes: bands)
    }

    static func decibels(of amplitude: Double) -> Double {
        20 * log10(max(amplitude, 1e-6))
    }

    private static func normalised(_ decibels: Double, reference: Double) -> Double {
        min(max((decibels - reference + dynamicRangeDB) / dynamicRangeDB, 0), 1)
    }

    private static func geometricEdges(count: Int) -> [Double] {
        let low = log10(lowestBandHz)
        let step = (log10(highestBandHz) - low) / Double(count - 1)
        return (0..<count).map { $0 == count - 1 ? highestBandHz : pow(10, low + Double($0) * step) }
    }
}
