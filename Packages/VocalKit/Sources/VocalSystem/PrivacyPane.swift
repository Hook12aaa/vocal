import Foundation

public enum PrivacyPane: Sendable {
    case microphone, accessibility, pasteboard

    var url: URL {
        URL(string: "x-apple.systempreferences:com.apple.preference.security?" + anchor)!
    }

    private var anchor: String {
        switch self {
        case .microphone: "Privacy_Microphone"
        case .accessibility: "Privacy_Accessibility"
        case .pasteboard: "Privacy_Pasteboard"
        }
    }
}
