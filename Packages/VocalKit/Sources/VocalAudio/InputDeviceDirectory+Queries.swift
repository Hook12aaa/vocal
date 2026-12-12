import CoreAudio

extension InputDeviceDirectory {
    func offerableInputs() throws -> [AudioInput] {
        try devices().filter { $0.inputStreams > 0 && !$0.isPrivateAggregate }.map { AudioInput(uid: $0.uid, name: $0.name) }
    }

    func systemDefaultInput() throws -> AudioInput? {
        guard let id = try defaultInputDevice() else { return nil }
        return try devices().first { $0.id == id }.map { AudioInput(uid: $0.uid, name: $0.name) }
    }

    func device(for selection: InputSelection) throws -> AudioDeviceID {
        switch selection {
        case .systemDefault:
            guard let id = try defaultInputDevice() else { throw MicRecorderError.noInputDevice }
            return id
        case .device(let uid):
            guard let device = try devices().first(where: { $0.uid == uid && $0.inputStreams > 0 }) else {
                throw MicRecorderError.inputDeviceMissing(uid: uid)
            }
            return device.id
        }
    }

    func inputToContinue(_ bound: BoundInput) throws -> BoundInput? {
        if !bound.pinned, try defaultInputDevice() == bound.device { return bound }
        let present = try devices().contains { $0.id == bound.device && $0.inputStreams > 0 }
        return present ? BoundInput(device: bound.device, pinned: true) : nil
    }

    func builtInInput(replacing lost: AudioDeviceID) throws -> AudioDeviceID? {
        try devices().first { $0.isBuiltIn && $0.inputStreams > 0 && $0.id != lost }?.id
    }
}
