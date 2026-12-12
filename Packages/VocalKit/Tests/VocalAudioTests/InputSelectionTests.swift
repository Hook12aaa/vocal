import AVFoundation
import Foundation
import Testing
import TestFixtures
import VocalCore
@testable import VocalAudio

private func firstSecondOfFixture() throws -> [AVAudioPCMBuffer] {
    Array(try fixtureBuffers(chunk: 16_000).prefix(1))
}

@Suite struct InputSelectionTests {
    private let builtInMic = InputDeviceRecord.builtInMic
    private let speakers = InputDeviceRecord.speakers
    private let airPods = InputDeviceRecord.airPods
    private let usbMic = InputDeviceRecord.usbMic
    private let engineAggregate = InputDeviceRecord.engineAggregate
    let folder: TemporaryFolder
    var takeURL: URL { folder.fileURL(named: "take.caf") }

    init() throws {
        folder = try TemporaryFolder()
    }

    @Test func listsOnlyOfferableInputDevicesInOrder() throws {
        let directory = FakeDeviceDirectory(devices: [builtInMic, speakers, engineAggregate, airPods],
                                           defaultInput: builtInMic.id)

        let inputs = try directory.offerableInputs()

        #expect(inputs == [
            AudioInput(uid: builtInMic.uid, name: builtInMic.name),
            AudioInput(uid: airPods.uid, name: airPods.name),
        ])
    }

    @Test func reportsTheSystemDefaultInput() throws {
        let directory = FakeDeviceDirectory(devices: [builtInMic, airPods], defaultInput: airPods.id)

        #expect(try directory.systemDefaultInput() == AudioInput(uid: airPods.uid, name: airPods.name))
    }

    @Test func recordsFromTheChosenDeviceWhenPresent() async throws {
        let url = takeURL
        let directory = FakeDeviceDirectory(devices: [builtInMic, airPods], defaultInput: builtInMic.id)
        let tap = BufferInputTap(buffers: try firstSecondOfFixture())
        let recorder = MicRecorder(tap: tap, devices: directory, input: .device(uid: airPods.uid))

        try await recorder.start(writingTo: url, onFrame: { _ in }, onInterruption: { _ in })
        try await recorder.stop()

        #expect(FileManager.default.fileExists(atPath: url.path))
        #expect(tap.boundInputs == [BoundInput(device: airPods.id, pinned: true)])
    }

    @Test func missingChosenDeviceFailsTheStartWithoutUsingAnother() async throws {
        let url = takeURL
        let directory = FakeDeviceDirectory(devices: [builtInMic], defaultInput: builtInMic.id)
        let tap = BufferInputTap(buffers: try firstSecondOfFixture())
        let recorder = MicRecorder(tap: tap, devices: directory, input: .device(uid: airPods.uid))

        await #expect(throws: MicRecorderError.inputDeviceMissing(uid: airPods.uid)) {
            try await recorder.start(writingTo: url, onFrame: { _ in }, onInterruption: { _ in })
        }
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func systemDefaultWithNoDefaultDeviceFailsTheStart() async throws {
        let url = takeURL
        let directory = FakeDeviceDirectory(devices: [speakers], defaultInput: nil)
        let tap = BufferInputTap(buffers: try firstSecondOfFixture())
        let recorder = MicRecorder(tap: tap, devices: directory, input: .systemDefault)

        await #expect(throws: MicRecorderError.noInputDevice) {
            try await recorder.start(writingTo: url, onFrame: { _ in }, onInterruption: { _ in })
        }
    }

    @Test func aNewSelectionAppliesToTheNextTake() async throws {
        let directory = FakeDeviceDirectory(devices: [builtInMic, airPods], defaultInput: builtInMic.id)
        let tap = BufferInputTap(buffers: try firstSecondOfFixture())
        let recorder = MicRecorder(tap: tap, devices: directory, input: .device(uid: "gone"))

        recorder.selectInput(.device(uid: airPods.uid))
        let url = takeURL
        try await recorder.start(writingTo: url, onFrame: { _ in }, onInterruption: { _ in })
        try await recorder.stop()

        #expect(FileManager.default.fileExists(atPath: url.path))
    }

    @Test func configurationChangeKeepsRecordingWhileTheChosenDeviceIsPresent() async throws {
        let directory = FakeDeviceDirectory(devices: [builtInMic, airPods], defaultInput: builtInMic.id)
        let tap = BufferInputTap(buffers: try firstSecondOfFixture())
        let recorder = MicRecorder(tap: tap, devices: directory, input: .device(uid: airPods.uid))
        let interruptions = InterruptionLog()

        try await recorder.start(writingTo: takeURL, onFrame: { _ in },
                                 onInterruption: interruptions.record)
        tap.simulateConfigurationChange()
        try await recorder.stop()

        #expect(interruptions.all.isEmpty)
    }

    @Test func midTakeSwitchToBuiltInKeepsWritingTheSameFile() async throws {
        let url = takeURL
        let directory = FakeDeviceDirectory(devices: [builtInMic, airPods], defaultInput: builtInMic.id)
        let tap = BufferInputTap(buffers: try tone(sampleRate: 24_000, channels: 1, toneChannel: 0, seconds: 1),
                                 afterReattach: try tone(sampleRate: 48_000, channels: 2, toneChannel: 0, seconds: 1))
        let recorder = MicRecorder(tap: tap, devices: directory, input: .device(uid: airPods.uid))
        let interruptions = InterruptionLog()

        try await recorder.start(writingTo: url, onFrame: { _ in },
                                 onInterruption: interruptions.record)
        directory.unplug(airPods.id)
        tap.simulateConfigurationChange()
        try await interruptions.waitForFirst()
        try await recorder.stop()

        #expect(interruptions.all == [.switchedToBuiltInMic])
        #expect(abs(try duration(of: url) - 2) <= 0.05)
        #expect(try rms(of: url, from: 0.1, to: 0.9) > 0.1)
        #expect(try rms(of: url, from: 1.1, to: 1.9) > 0.1)
    }

    @Test func builtInMicLostMeansUnplugged() async throws {
        let directory = FakeDeviceDirectory(devices: [builtInMic, airPods], defaultInput: airPods.id)
        let tap = BufferInputTap(buffers: try firstSecondOfFixture())
        let recorder = MicRecorder(tap: tap, devices: directory, input: .device(uid: builtInMic.uid))
        let interruptions = InterruptionLog()

        try await recorder.start(writingTo: takeURL, onFrame: { _ in },
                                 onInterruption: interruptions.record)
        directory.unplug(builtInMic.id)
        tap.simulateConfigurationChange()
        try await interruptions.waitForFirst()
        try await recorder.stop()

        #expect(interruptions.all == [.deviceLost])
    }

    @Test func chosenMicLostWithNoBuiltInMeansUnplugged() async throws {
        let directory = FakeDeviceDirectory(devices: [usbMic, airPods], defaultInput: usbMic.id)
        let tap = BufferInputTap(buffers: try firstSecondOfFixture())
        let recorder = MicRecorder(tap: tap, devices: directory, input: .device(uid: airPods.uid))
        let interruptions = InterruptionLog()

        try await recorder.start(writingTo: takeURL, onFrame: { _ in },
                                 onInterruption: interruptions.record)
        directory.unplug(airPods.id)
        tap.simulateConfigurationChange()
        try await interruptions.waitForFirst()
        try await recorder.stop()

        #expect(interruptions.all == [.deviceLost])
    }

    @Test func aDeviceQueryThatFailsMidTakeMeansUnpluggedAndStopStillSucceeds() async throws {
        let directory = FakeDeviceDirectory(devices: [builtInMic, airPods], defaultInput: airPods.id)
        let tap = BufferInputTap(buffers: try firstSecondOfFixture())
        let recorder = MicRecorder(tap: tap, devices: directory, input: .device(uid: airPods.uid))
        let interruptions = InterruptionLog()

        try await recorder.start(writingTo: takeURL, onFrame: { _ in },
                                 onInterruption: interruptions.record)
        directory.failingQueries = true
        tap.simulateConfigurationChange()
        let first = try await interruptions.waitForFirst()
        try await recorder.stop()

        #expect(first == .deviceLost)
    }

    @Test func aFailedDefaultDeviceQueryStillFallsBackToTheBuiltInMic() async throws {
        let directory = FakeDeviceDirectory(devices: [builtInMic, airPods], defaultInput: airPods.id)
        let tap = BufferInputTap(buffers: try firstSecondOfFixture())
        let recorder = MicRecorder(tap: tap, devices: directory, input: .systemDefault)
        let interruptions = InterruptionLog()

        try await recorder.start(writingTo: takeURL, onFrame: { _ in },
                                 onInterruption: interruptions.record)
        directory.failingDefaultQuery = true
        tap.simulateConfigurationChange()
        let first = try await interruptions.waitForFirst()
        try await recorder.stop()

        #expect(first == .switchedToBuiltInMic)
        #expect(interruptions.all == [.switchedToBuiltInMic])
    }

    @Test func systemDefaultTakeContinuesWhileItsDeviceIsStillTheDefault() async throws {
        let directory = FakeDeviceDirectory(devices: [builtInMic, airPods], defaultInput: builtInMic.id)
        let tap = BufferInputTap(buffers: try firstSecondOfFixture())
        let recorder = MicRecorder(tap: tap, devices: directory, input: .systemDefault)
        let interruptions = InterruptionLog()

        try await recorder.start(writingTo: takeURL, onFrame: { _ in },
                                 onInterruption: interruptions.record)
        tap.simulateConfigurationChange()
        try await recorder.stop()

        #expect(interruptions.all.isEmpty)
    }

    @Test func systemDefaultTakeStaysOnItsDeviceWhenTheDefaultMoves() async throws {
        let url = takeURL
        let directory = FakeDeviceDirectory(devices: [usbMic, airPods], defaultInput: usbMic.id)
        let tap = BufferInputTap(buffers: try firstSecondOfFixture(), afterReattach: try firstSecondOfFixture())
        let recorder = MicRecorder(tap: tap, devices: directory, input: .systemDefault)
        let interruptions = InterruptionLog()

        try await recorder.start(writingTo: url, onFrame: { _ in },
                                 onInterruption: interruptions.record)
        directory.makeDefault(airPods.id)
        tap.simulateConfigurationChange()
        try await recorder.stop()

        #expect(interruptions.all.isEmpty)
        #expect(abs(try duration(of: url) - 2) <= 0.05)
        #expect(tap.boundInputs == [
            BoundInput(device: usbMic.id, pinned: false),
            BoundInput(device: usbMic.id, pinned: true),
        ])
    }
}
