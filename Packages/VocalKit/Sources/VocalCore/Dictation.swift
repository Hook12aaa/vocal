import Foundation

public struct Dictation: Sendable, Equatable, Identifiable {
    public let id: String
    public let at: Date
    public let app: String?
    public let text: String

    public init(id: String, at: Date, app: String?, text: String) {
        self.id = id
        self.at = at
        self.app = app
        self.text = text
    }
}
