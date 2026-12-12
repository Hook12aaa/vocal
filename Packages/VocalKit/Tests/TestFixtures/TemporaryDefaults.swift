import Foundation
import Testing

public final class TemporaryDefaults {
    public let defaults: UserDefaults
    private let folder: TemporaryFolder

    public init() throws {
        folder = try TemporaryFolder()
        defaults = try #require(UserDefaults(suiteName: folder.fileURL(named: "defaults").path))
    }
}
