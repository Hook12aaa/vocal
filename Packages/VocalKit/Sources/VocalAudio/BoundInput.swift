import CoreAudio

struct BoundInput: Equatable {
    let device: AudioDeviceID
    let pinned: Bool
}

extension BoundInput {
    static func chosen(_ device: AudioDeviceID, for selection: InputSelection, unitEverPinned: Bool) -> BoundInput {
        let followsSystemDefaultAggregate = !unitEverPinned && selection == .systemDefault
        return BoundInput(device: device, pinned: !followsSystemDefaultAggregate)
    }
}
