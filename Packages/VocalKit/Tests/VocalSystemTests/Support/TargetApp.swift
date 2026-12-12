import AppKit
import Foundation
import VocalSystem

enum ReadTiming {
    case immediate
    case gated
}

final class TargetApp: KeyEventPosting, @unchecked Sendable {
    struct Event: Equatable {
        let keyCode: CGKeyCode
        let keyDown: Bool
        let flags: CGEventFlags
    }

    private let pasteboard: NSPasteboard
    private let takesPaste: Bool
    private let readTiming: ReadTiming
    private let afterKeyDown: @Sendable (NSPasteboard) -> Void
    private let lock = NSLock()
    private var recorded: [Event] = []
    private var read: [String?] = []

    init(pasteboard: NSPasteboard, takesPaste: Bool = true, readTiming: ReadTiming = .immediate,
         afterKeyDown: @escaping @Sendable (NSPasteboard) -> Void = { _ in }) {
        self.pasteboard = pasteboard
        self.takesPaste = takesPaste
        self.readTiming = readTiming
        self.afterKeyDown = afterKeyDown
    }

    var events: [Event] { lock.withLock { recorded } }
    var pasted: [String?] { lock.withLock { read } }
    var keyDownPosted: Bool { lock.withLock { recorded.contains { $0.keyDown } } }

    func post(keyCode: CGKeyCode, keyDown: Bool, flags: CGEventFlags) throws {
        lock.withLock { recorded.append(Event(keyCode: keyCode, keyDown: keyDown, flags: flags)) }
        guard keyDown else { return }
        if takesPaste, readTiming == .immediate {
            releaseRead()
        }
        afterKeyDown(pasteboard)
    }

    func releaseRead() {
        let text = pasteboard.string(forType: .string)
        lock.withLock { read.append(text) }
    }
}
