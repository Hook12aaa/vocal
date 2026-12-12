import CoreAudio

public enum MicRecorderError: Error, Equatable {
    case alreadyRecording
    case notRecording
    case noInputDevice
    case inputDeviceMissing(uid: String)
    case inputDeviceQueryFailed(OSStatus)
    case inputDeviceSelectionFailed(OSStatus)
    case conversionFailed
}
