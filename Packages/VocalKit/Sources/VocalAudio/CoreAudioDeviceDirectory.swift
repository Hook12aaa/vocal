import CoreAudio
import Foundation

struct CoreAudioDeviceDirectory: InputDeviceDirectory {
    func devices() throws -> [InputDeviceRecord] {
        let system = AudioObjectID(kAudioObjectSystemObject)
        var address = Self.address(kAudioHardwarePropertyDevices)
        var size: UInt32 = 0
        try Self.check(AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size))
        var ids = [AudioDeviceID](repeating: kAudioObjectUnknown, count: Int(size) / MemoryLayout<AudioDeviceID>.size)
        try Self.check(AudioObjectGetPropertyData(system, &address, 0, nil, &size, &ids))
        return try ids.map { id in
            let transport = try Self.transportType(of: id)
            return InputDeviceRecord(id: id, uid: try Self.string(kAudioDevicePropertyDeviceUID, of: id),
                                     name: try Self.string(kAudioObjectPropertyName, of: id),
                                     inputStreams: try Self.inputStreamCount(of: id),
                                     isPrivateAggregate: try Self.isPrivateAggregate(id, transport: transport),
                                     isBuiltIn: transport == kAudioDeviceTransportTypeBuiltIn)
        }
    }

    func defaultInputDevice() throws -> AudioDeviceID? {
        var address = Self.address(kAudioHardwarePropertyDefaultInputDevice)
        var device = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        try Self.check(AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device))
        return device == kAudioObjectUnknown ? nil : device
    }

    private static func inputStreamCount(of id: AudioDeviceID) throws -> Int {
        var address = address(kAudioDevicePropertyStreams, scope: kAudioObjectPropertyScopeInput)
        var size: UInt32 = 0
        try check(AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size))
        return Int(size) / MemoryLayout<AudioStreamID>.size
    }

    private static func transportType(of id: AudioDeviceID) throws -> UInt32 {
        var transportAddress = address(kAudioDevicePropertyTransportType)
        var transport: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        try check(AudioObjectGetPropertyData(id, &transportAddress, 0, nil, &size, &transport))
        return transport
    }

    private static func isPrivateAggregate(_ id: AudioDeviceID, transport: UInt32) throws -> Bool {
        guard transport == kAudioDeviceTransportTypeAggregate else { return false }
        var compositionAddress = address(kAudioAggregateDevicePropertyComposition)
        var composition: Unmanaged<CFDictionary>?
        var size = UInt32(MemoryLayout<Unmanaged<CFDictionary>?>.size)
        try check(AudioObjectGetPropertyData(id, &compositionAddress, 0, nil, &size, &composition))
        guard let composition = composition?.takeRetainedValue() as? [String: Any] else {
            throw MicRecorderError.inputDeviceQueryFailed(kAudioHardwareUnspecifiedError)
        }
        return (composition[kAudioAggregateDeviceIsPrivateKey] as? NSNumber)?.boolValue == true
    }

    private static func string(_ selector: AudioObjectPropertySelector, of id: AudioDeviceID) throws -> String {
        var address = address(selector)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        try check(AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value))
        guard let value else { throw MicRecorderError.inputDeviceQueryFailed(kAudioHardwareUnspecifiedError) }
        return value.takeRetainedValue() as String
    }

    private static func address(_ selector: AudioObjectPropertySelector,
                                scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    private static func check(_ status: OSStatus) throws {
        guard status == noErr else { throw MicRecorderError.inputDeviceQueryFailed(status) }
    }
}
