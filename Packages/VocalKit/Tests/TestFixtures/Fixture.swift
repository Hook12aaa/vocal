import Foundation

public struct FixtureFeatures: Decodable, Sendable {
    public let fps: Int
    public let durationSeconds: Double
    public let level: [Double]
    public let bands: [[Double]]
    public let transcript: String
    public let wordCount: Int
}

public enum Fixture {
    public static var sampleWAV: URL {
        Bundle.module.url(forResource: "sample", withExtension: "wav")!
    }

    public static var longDictationText: URL {
        Bundle.module.url(forResource: "long-dictation", withExtension: "txt")!
    }

    public static func features() throws -> FixtureFeatures {
        let url = Bundle.module.url(forResource: "features", withExtension: "json")!
        return try JSONDecoder().decode(FixtureFeatures.self, from: Data(contentsOf: url))
    }
}
