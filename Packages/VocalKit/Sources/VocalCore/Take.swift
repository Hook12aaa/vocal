import Foundation

public struct Take: Sendable {
    public let id: TakeID
    public let fileURL: URL
    public let startedAt: Date
    public var target: FocusTarget?
    public var secureInput: Bool

    public init(id: TakeID, fileURL: URL, startedAt: Date, target: FocusTarget? = nil, secureInput: Bool = false) {
        self.id = id
        self.fileURL = fileURL
        self.startedAt = startedAt
        self.target = target
        self.secureInput = secureInput
    }
}
