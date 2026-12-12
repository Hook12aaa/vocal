import CoreAudio

protocol InputDeviceDirectory: Sendable {
    func devices() throws -> [InputDeviceRecord]
    func defaultInputDevice() throws -> AudioDeviceID?
}
