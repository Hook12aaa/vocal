import AVFoundation
import Foundation
import os
import Testing
import TestFixtures
import VocalCore
@testable import VocalAudio

private let fixtureDuration = 7.42

private func unplugTheDefaultMicLeavingAirPods(in directory: FakeDeviceDirectory) {
    directory.unplug(InputDeviceRecord.builtInMic.id)
    directory.makeDefault(InputDeviceRecord.airPods.id)
}

@Suite struct MicRecorderTests {
    private let directory = FakeDeviceDirectory(devices: [.builtInMic, .airPods],
                                                defaultInput: InputDeviceRecord.builtInMic.id)
    let folder: TemporaryFolder
    var takeURL: URL { folder.fileURL(named: "take.caf") }

    init() throws {
        folder = try TemporaryFolder()
    }

    private func micRecorder(recordingFrom tap: BufferInputTap) -> MicRecorder {
        MicRecorder(tap: tap, devices: directory, input: .systemDefault)
    }

    private func bufferRecorder(_ buffers: [AVAudioPCMBuffer]) -> MicRecorder {
        micRecorder(recordingFrom: BufferInputTap(buffers: buffers))
    }

    @Test func writesPlayableFileOfSameDuration() async throws {
        let url = takeURL
        let recorder = bufferRecorder(try fixtureBuffers())

        try await recorder.start(writingTo: url, onFrame: { _ in }, onInterruption: { _ in })
        try await recorder.stop()

        let file = try AVAudioFile(forReading: url)
        #expect(file.fileFormat.sampleRate == 16_000)
        #expect(file.fileFormat.channelCount == 1)
        #expect(file.fileFormat.commonFormat == .pcmFormatFloat32)
        #expect(abs(try duration(of: url) - fixtureDuration) <= 0.05)
    }

    @Test func emitsFramesWhileRecording() async throws {
        let url = takeURL
        let recorder = bufferRecorder(try fixtureBuffers())
        let frameCount = OSAllocatedUnfairLock(initialState: 0)

        try await recorder.start(writingTo: url, onFrame: { _ in frameCount.withLock { $0 += 1 } },
                                 onInterruption: { _ in })
        try await eventually { frameCount.withLock { $0 } >= 440 }
        try await recorder.stop()

        #expect(abs(frameCount.withLock { $0 } - 444) <= 2)
    }

    @Test func fileIsReadableBeforeStop() async throws {
        let url = takeURL
        let buffers = try fixtureBuffers()
        let recorder = bufferRecorder(buffers)
        let halfwayFrame = 444 / 2
        let frameCount = OSAllocatedUnfairLock(initialState: 0)
        let midRecordingDuration = OSAllocatedUnfairLock<Result<Double, any Error>?>(initialState: nil)

        try await recorder.start(
            writingTo: url,
            onFrame: { _ in
                let index = frameCount.withLock { count in
                    count += 1
                    return count
                }
                if index == halfwayFrame {
                    midRecordingDuration.withLock { $0 = Result { try duration(of: url) } }
                }
            },
            onInterruption: { _ in })
        try await eventually { midRecordingDuration.withLock { $0 } != nil }
        let readMidRecording = try #require(midRecordingDuration.withLock { $0 })
        try await recorder.stop()

        #expect(try readMidRecording.get() >= 3.0)
    }

    @Test func deviceLossFinalisesFile() async throws {
        let url = takeURL
        let tap = BufferInputTap(buffers: try fixtureBuffers())
        let recorder = micRecorder(recordingFrom: tap)
        let interruptions = InterruptionLog()

        try await recorder.start(writingTo: url, onFrame: { _ in },
                                 onInterruption: interruptions.record)
        unplugTheDefaultMicLeavingAirPods(in: directory)
        tap.simulateConfigurationChange()
        try await interruptions.waitForFirst()

        #expect(interruptions.all.count == 1)
        #expect(abs(try duration(of: url) - fixtureDuration) <= 0.05)
        try await recorder.stop()
    }

    @Test(arguments: [false, true])
    func configurationChangeWhileStoppingLeavesInputFreeForNextTake(unplugged: Bool) async throws {
        let url = takeURL
        let tap = BufferInputTap(buffers: try fixtureBuffers())
        let recorder = micRecorder(recordingFrom: tap)
        tap.onDetach = { [directory] detachedTap in
            if unplugged { unplugTheDefaultMicLeavingAirPods(in: directory) }
            detachedTap.simulateConfigurationChange()
        }
        let interruptions = InterruptionLog()

        try await recorder.start(writingTo: url, onFrame: { _ in },
                                 onInterruption: interruptions.record)
        try await recorder.stop()

        #expect(interruptions.all.isEmpty)
        #expect(abs(try duration(of: url) - fixtureDuration) <= 0.05)

        let next = folder.fileURL(named: "next.caf")
        try await recorder.start(writingTo: next, onFrame: { _ in }, onInterruption: { _ in })
        try await recorder.stop()
        #expect(abs(try duration(of: next) - fixtureDuration) <= 0.05)
    }

    @Test func deviceLostMidTakeKeepsAudioAndLetsNextTakeStart() async throws {
        let url = takeURL
        let tap = BufferInputTap(buffers: try fixtureBuffers())
        let recorder = micRecorder(recordingFrom: tap)
        let interruptions = InterruptionLog()

        try await recorder.start(writingTo: url, onFrame: { _ in },
                                 onInterruption: interruptions.record)
        unplugTheDefaultMicLeavingAirPods(in: directory)
        tap.simulateConfigurationChange()
        try await interruptions.waitForFirst()
        try await recorder.stop()

        #expect(interruptions.all == [.deviceLost])
        #expect(abs(try duration(of: url) - fixtureDuration) <= 0.05)

        let next = folder.fileURL(named: "next.caf")
        try await recorder.start(writingTo: next, onFrame: { _ in }, onInterruption: { _ in })
        try await recorder.stop()
        #expect(abs(try duration(of: next) - fixtureDuration) <= 0.05)
    }

    @Test func stereoInputWithVoiceOnlyOnSecondChannelIsKept() async throws {
        let url = takeURL
        let recorder = bufferRecorder(try tone(sampleRate: 48_000, channels: 2, toneChannel: 1, seconds: 2))

        try await recorder.start(writingTo: url, onFrame: { _ in }, onInterruption: { _ in })
        try await recorder.stop()

        let file = try AVAudioFile(forReading: url)
        #expect(file.fileFormat.sampleRate == 16_000)
        #expect(file.fileFormat.channelCount == 1)
        #expect(abs(try duration(of: url) - 2) <= 0.05)
        #expect(try rms(of: url, from: 0.1, to: 1.9) > 0.1)
    }

    @Test func inputFormatChangeMidTakeKeepsAudioFromBothFormats() async throws {
        let url = takeURL
        let before = try tone(sampleRate: 48_000, channels: 2, toneChannel: 0, seconds: 1)
        let after = try tone(sampleRate: 44_100, channels: 1, toneChannel: 0, seconds: 1, chunk: 4_410)
        let recorder = bufferRecorder(before + after)

        try await recorder.start(writingTo: url, onFrame: { _ in }, onInterruption: { _ in })
        try await recorder.stop()

        #expect(abs(try duration(of: url) - 2) <= 0.05)
        #expect(try rms(of: url, from: 0.1, to: 0.9) > 0.1)
        #expect(try rms(of: url, from: 1.1, to: 1.9) > 0.1)
    }

    @Test func writeFailureMidTakeInterruptsAndKeepsWhatWasWritten() async throws {
        let url = takeURL
        let buffers = try fixtureBuffers()
        let half = buffers.count / 2
        let unconvertible = try #require(AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 1, channels: 1,
                                                       interleaved: false))
        let poison = try #require(AVAudioPCMBuffer(pcmFormat: unconvertible, frameCapacity: 1))
        poison.frameLength = 1
        let recorder = bufferRecorder(Array(buffers[..<half]) + [poison] + Array(buffers[half...]))
        let interruptions = InterruptionLog()

        try await recorder.start(writingTo: url, onFrame: { _ in },
                                 onInterruption: interruptions.record)
        try await interruptions.waitForFirst()
        await #expect(throws: MicRecorderError.conversionFailed) { try await recorder.stop() }

        #expect(interruptions.all == [.writeFailed])
        let halfDuration = Double(half) * 1_600 / 16_000
        #expect(abs(try duration(of: url) - halfDuration) <= 0.05)

        let next = folder.fileURL(named: "next.caf")
        let healthy = bufferRecorder(buffers)
        try await healthy.start(writingTo: next, onFrame: { _ in }, onInterruption: { _ in })
        try await healthy.stop()
    }
}
