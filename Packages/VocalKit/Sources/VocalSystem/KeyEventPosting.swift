import CoreGraphics

public protocol KeyEventPosting: Sendable {
    func post(keyCode: CGKeyCode, keyDown: Bool, flags: CGEventFlags) throws
}
