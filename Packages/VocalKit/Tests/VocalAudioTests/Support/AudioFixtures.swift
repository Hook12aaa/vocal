import AVFoundation
import Testing
import TestFixtures

func fixtureBuffers(chunk: AVAudioFrameCount = 1_600) throws -> [AVAudioPCMBuffer] {
    let file = try AVAudioFile(forReading: Fixture.sampleWAV, commonFormat: .pcmFormatFloat32, interleaved: false)
    var buffers: [AVAudioPCMBuffer] = []
    while file.framePosition < file.length {
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: chunk))
        try file.read(into: buffer, frameCount: chunk)
        buffers.append(buffer)
    }
    return buffers
}

func tone(sampleRate: Double, channels: AVAudioChannelCount, toneChannel: Int, seconds: Double,
          chunk: AVAudioFrameCount = 4_800) throws -> [AVAudioPCMBuffer] {
    let format = try #require(AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: sampleRate,
                                            channels: channels, interleaved: false))
    let total = Int(sampleRate * seconds)
    var buffers: [AVAudioPCMBuffer] = []
    var written = 0
    while written < total {
        let count = min(Int(chunk), total - written)
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)))
        buffer.frameLength = AVAudioFrameCount(count)
        let data = try #require(buffer.floatChannelData)
        for channel in 0..<Int(channels) {
            for frame in 0..<count {
                let time = Double(written + frame) / sampleRate
                data[channel][frame] = channel == toneChannel ? Float(0.5 * sin(2 * .pi * 440 * time)) : 0
            }
        }
        buffers.append(buffer)
        written += count
    }
    return buffers
}

func rms(of url: URL, from start: Double, to end: Double) throws -> Double {
    let file = try AVAudioFile(forReading: url, commonFormat: .pcmFormatFloat32, interleaved: false)
    let rate = file.processingFormat.sampleRate
    file.framePosition = AVAudioFramePosition(start * rate)
    let count = AVAudioFrameCount((end - start) * rate)
    let buffer = try #require(AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: count))
    try file.read(into: buffer, frameCount: count)
    let samples = try #require(buffer.floatChannelData)[0]
    let energy = (0..<Int(buffer.frameLength)).reduce(0.0) { $0 + Double(samples[$1] * samples[$1]) }
    return (energy / Double(buffer.frameLength)).squareRoot()
}

func duration(of url: URL) throws -> Double {
    let file = try AVAudioFile(forReading: url)
    return Double(file.length) / file.fileFormat.sampleRate
}
