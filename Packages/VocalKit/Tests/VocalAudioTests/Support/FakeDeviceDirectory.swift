import CoreAudio
import os
@testable import VocalAudio

final class FakeDeviceDirectory: InputDeviceDirectory, Sendable {
    private struct DeviceQueryFailure: Error {}

    private let state: OSAllocatedUnfairLock<(
        devices: [InputDeviceRecord], defaultInput: AudioDeviceID?, failingQueries: Bool, failingDefaultQuery: Bool)>

    var failingDefaultQuery: Bool {
        get { state.withLock { $0.failingDefaultQuery } }
        set { state.withLock { $0.failingDefaultQuery = newValue } }
    }

    var failingQueries: Bool {
        get { state.withLock { $0.failingQueries } }
        set { state.withLock { $0.failingQueries = newValue } }
    }

    init(devices: [InputDeviceRecord], defaultInput: AudioDeviceID?) {
        state = OSAllocatedUnfairLock(initialState: (devices, defaultInput, false, false))
    }

    func devices() throws -> [InputDeviceRecord] {
        try state.withLock {
            if $0.failingQueries { throw DeviceQueryFailure() }
            return $0.devices
        }
    }

    func defaultInputDevice() throws -> AudioDeviceID? {
        try state.withLock {
            if $0.failingQueries || $0.failingDefaultQuery { throw DeviceQueryFailure() }
            return $0.defaultInput
        }
    }

    func makeDefault(_ id: AudioDeviceID) {
        state.withLock { $0.defaultInput = id }
    }

    func unplug(_ id: AudioDeviceID) {
        state.withLock { $0.devices.removeAll { $0.id == id } }
    }
}

extension InputDeviceRecord {
    static let builtInMic = InputDeviceRecord(id: 41, uid: "BuiltInMicrophoneDevice", name: "MacBook Pro Microphone",
                                              inputStreams: 1, isPrivateAggregate: false, isBuiltIn: true)
    static let speakers = InputDeviceRecord(id: 42, uid: "BuiltInSpeakerDevice", name: "MacBook Pro Speakers",
                                            inputStreams: 0, isPrivateAggregate: false, isBuiltIn: true)
    static let airPods = InputDeviceRecord(id: 57, uid: "AA-BB-CC:input", name: "AirPods Pro", inputStreams: 1,
                                           isPrivateAggregate: false, isBuiltIn: false)
    static let usbMic = InputDeviceRecord(id: 63, uid: "AppleUSBAudioEngine:Blue:Yeti:1", name: "Yeti", inputStreams: 1,
                                          isPrivateAggregate: false, isBuiltIn: false)
    static let engineAggregate = InputDeviceRecord(id: 181, uid: "CADefaultDeviceAggregate-40533-0",
                                                   name: "CADefaultDeviceAggregate-40533-0", inputStreams: 1,
                                                   isPrivateAggregate: true, isBuiltIn: false)
}
