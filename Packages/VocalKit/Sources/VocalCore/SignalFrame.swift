public struct SignalFrame: Sendable, Equatable {
    public static let bandCount = 24

    public let level: Double
    public let bands: [Double]

    public init(level: Double, bands: [Double]) {
        self.level = level
        self.bands = bands
    }
}
