import AppKit
import VocalCore

extension PasteboardAccessState {
    static let accessBehaviorArrived = OperatingSystemVersion(majorVersion: 15, minorVersion: 4, patchVersion: 0)

    public static func allowsSilentRead(_ pasteboard: NSPasteboard) -> Bool {
        of(pasteboard).readsSilently
    }

    public static func askByReading(_ pasteboard: NSPasteboard) {
        _ = pasteboard.string(forType: .string)
    }

    var readsSilently: Bool {
        self == .allowed
    }

    public static func of(_ pasteboard: NSPasteboard) -> PasteboardAccessState {
        of(pasteboard, on: ProcessInfo.processInfo.operatingSystemVersion)
    }

    static func of(_ pasteboard: NSPasteboard, on system: OperatingSystemVersion) -> PasteboardAccessState {
        guard system.isAtLeast(accessBehaviorArrived), #available(macOS 15.4, *) else { return .allowed }
        return of(pasteboard.accessBehavior)
    }

    @available(macOS 15.4, *)
    static func of(_ behavior: NSPasteboard.AccessBehavior) -> PasteboardAccessState {
        switch behavior {
        case .default: .neverAsked
        case .ask, .alwaysDeny: .askOrDenied
        case .alwaysAllow: .allowed
        @unknown default: .askOrDenied
        }
    }
}

private extension OperatingSystemVersion {
    func isAtLeast(_ other: OperatingSystemVersion) -> Bool {
        (majorVersion, minorVersion, patchVersion) >= (other.majorVersion, other.minorVersion, other.patchVersion)
    }
}
