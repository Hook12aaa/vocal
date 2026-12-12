import CoreAudio

struct InputDeviceRecord: Equatable, Sendable {
    let id: AudioDeviceID
    let uid: String
    let name: String
    let inputStreams: Int
    let isPrivateAggregate: Bool
    let isBuiltIn: Bool
}
