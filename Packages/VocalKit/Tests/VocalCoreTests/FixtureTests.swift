import Testing
import TestFixtures

@Test func fixtureFeaturesLoad() throws {
    let features = try Fixture.features()
    #expect(features.wordCount == 24)
    #expect(features.level.count == 444)
}
