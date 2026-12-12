import Foundation
import Testing
import TestFixtures
import VocalCore
@testable import VocalEngines

struct ModelStoreTests {
    @Test func emptyFolderIsNotInstalled() throws {
        let root = try TemporaryFolder()
        let store = ModelStore(root: root.url)
        let folder = store.modelFolder
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("not a model".utf8).write(to: folder.appendingPathComponent("README.md"))

        #expect(!store.isInstalled())
    }

    @Test func makeTranscriberThrowsMissing() async throws {
        let root = try TemporaryFolder()
        let store = ModelStore(root: root.url)

        await #expect(throws: TranscriberError.modelMissing) {
            _ = try await store.makeTranscriber()
        }
    }
}
