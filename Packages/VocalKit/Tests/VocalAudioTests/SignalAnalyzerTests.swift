import AVFoundation
import Testing
import TestFixtures
import VocalCore
@testable import VocalAudio

private func decodedFixture() throws -> [Float] {
    let file = try AVAudioFile(forReading: Fixture.sampleWAV, commonFormat: .pcmFormatFloat32, interleaved: false)
    let buffer = try #require(AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)))
    try file.read(into: buffer)
    return Array(UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)))
}

private func analyze(_ samples: [Float], chunk: Int) -> [SignalFrame] {
    var analyzer = SignalAnalyzer()
    var frames: [SignalFrame] = []
    var start = 0
    while start < samples.count {
        let end = min(start + chunk, samples.count)
        frames += analyzer.push(Array(samples[start..<end]))
        start = end
    }
    return frames
}

private func pearson(_ a: [Double], _ b: [Double]) -> Double {
    let n = Double(a.count)
    let meanA = a.reduce(0, +) / n
    let meanB = b.reduce(0, +) / n
    var cov = 0.0, varA = 0.0, varB = 0.0
    for (x, y) in zip(a, b) {
        cov += (x - meanA) * (y - meanB)
        varA += (x - meanA) * (x - meanA)
        varB += (y - meanB) * (y - meanB)
    }
    return cov / (varA * varB).squareRoot()
}

@Suite struct SignalAnalyzerTests {
    @Test func levelMatchesReferenceFixture() throws {
        let reference = try Fixture.features()
        let frames = analyze(try decodedFixture(), chunk: 512)
        #expect(reference.level.count == 444)
        #expect(frames.count == reference.level.count + 1)
        for (index, expected) in reference.level.enumerated() {
            #expect(abs(frames[index].level - expected) <= 0.02, "frame \(index)")
        }
    }

    @Test func bandsCorrelateWithReference() throws {
        let reference = try Fixture.features()
        let frames = analyze(try decodedFixture(), chunk: 512)
        for band in 0..<SignalFrame.bandCount {
            let expected = reference.bands.map { $0[band] }
            let actual = frames.prefix(expected.count).map { $0.bands[band] }
            if expected.allSatisfy({ $0 == expected[0] }) {
                #expect(actual.allSatisfy { $0 == expected[0] }, "band \(band) constant in reference")
                continue
            }
            #expect(pearson(expected, actual) >= 0.95, "band \(band)")
        }
    }

    @Test func bandReferenceDBIsTheMaximumMeasuredOnTheFixture() throws {
        var analyzer = SignalAnalyzer()
        let measured = analyzer.pushRaw(try decodedFixture())
            .flatMap(\.bandMagnitudes)
            .map { SignalAnalyzer.decibels(of: $0) }
            .max()!
        #expect(abs(measured - SignalAnalyzer.bandReferenceDB) < 0.01)
    }

    @Test func chunkingDoesNotChangeOutput() throws {
        let samples = try decodedFixture()
        #expect(analyze(samples, chunk: 160) == analyze(samples, chunk: 4096))
    }
}
