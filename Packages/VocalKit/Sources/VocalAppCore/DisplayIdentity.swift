public struct DisplayIdentity: Equatable, Sendable {
    public let name: String
    public let uuid: String?

    public init(name: String, uuid: String?) {
        self.name = name
        self.uuid = uuid
    }
}
