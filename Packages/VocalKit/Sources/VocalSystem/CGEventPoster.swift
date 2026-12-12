import CoreGraphics

public struct CGEventPoster: KeyEventPosting {
    public init() {}

    public func post(keyCode: CGKeyCode, keyDown: Bool, flags: CGEventFlags) throws {
        try event(keyCode: keyCode, keyDown: keyDown, flags: flags).post(tap: .cghidEventTap)
    }

    func event(keyCode: CGKeyCode, keyDown: Bool, flags: CGEventFlags) throws -> CGEvent {
        guard let sourceIgnoringHeldModifiers = CGEventSource(stateID: .privateState),
              let event = CGEvent(keyboardEventSource: sourceIgnoringHeldModifiers, virtualKey: keyCode, keyDown: keyDown) else {
            throw TextInsertionError.keyEventCreationFailed
        }
        event.flags = flags
        return event
    }
}
