public struct PillPlacement: Codable, Equatable, Sendable {
    public let bottomCentreX: Double
    public let bottomCentreY: Double
    public let displayUUID: String

    public init(bottomCentreX: Double, bottomCentreY: Double, displayUUID: String) {
        self.bottomCentreX = bottomCentreX
        self.bottomCentreY = bottomCentreY
        self.displayUUID = displayUUID
    }

    private enum CodingKeys: String, CodingKey {
        case bottomCentreX = "anchorX"
        case bottomCentreY = "anchorY"
        case displayUUID = "screenID"
    }
}
