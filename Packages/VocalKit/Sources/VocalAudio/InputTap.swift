import AVFoundation

protocol InputTap: AnyObject {
    var unitEverPinned: Bool { get }
    func attach(_ input: BoundInput, deliveringTo receiver: @escaping @Sendable (AVAudioPCMBuffer) -> Void) throws
    func reattach(_ input: BoundInput, deliveringTo receiver: @escaping @Sendable (AVAudioPCMBuffer) -> Void) throws
    func detach()
    func observeConfigurationChanges(_ handler: @escaping @Sendable () -> Void)
}
