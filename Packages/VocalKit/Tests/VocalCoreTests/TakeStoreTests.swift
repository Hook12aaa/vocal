import Foundation
import Testing
import TestFixtures
import VocalCore

struct TakeStoreTests {
    let folder: TemporaryFolder
    let store: TakeStore

    init() throws {
        folder = try TemporaryFolder()
        store = try TakeStore(root: folder.url)
    }

    @Test func initCreatesRootDirectory() throws {
        var isDirectory: ObjCBool = false
        #expect(FileManager.default.fileExists(atPath: folder.url.path, isDirectory: &isDirectory))
        #expect(isDirectory.boolValue)
    }

    @Test func urlOfATakeIsUUIDCafUnderRoot() throws {
        let id = TakeID()
        #expect(store.url(of: id) == folder.url.appendingPathComponent("\(id.rawValue.uuidString).caf"))
    }

    @Test func discardRemovesFile() throws {
        let id = TakeID()
        let url = store.url(of: id)
        try Data([1]).write(to: url)
        try store.discard(id)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func markFailedKeepsOnlyMostRecent() throws {
        let a = TakeID()
        let b = TakeID()
        try Data([1]).write(to: store.url(of: a))
        try Data([2]).write(to: store.url(of: b))

        try store.markFailed(a)
        let failedA = try #require(try store.failedTake())
        try store.markFailed(b)

        let failedB = try #require(try store.failedTake())
        #expect(failedB.lastPathComponent == store.failedTakeURL(forTakeAt: store.url(of: b)).lastPathComponent)
        #expect(!FileManager.default.fileExists(atPath: failedA.path))
        #expect(!FileManager.default.fileExists(atPath: store.url(of: b).path))
    }

    @Test func aFailedTakeIsStoredUnderTheFailedPrefix() throws {
        let id = TakeID()
        try Data([1]).write(to: store.url(of: id))
        try store.markFailed(id)
        let failed = try #require(try store.failedTake())
        #expect(failed.lastPathComponent == "failed-\(id.rawValue.uuidString).caf")
    }

    @Test func failedTakeIsNilWhenNoneMarked() throws {
        #expect(try store.failedTake() == nil)
    }

    @Test func orphansAreTheUnfinishedTakeURLs() throws {
        let a = TakeID()
        let b = TakeID()
        try Data([1]).write(to: store.url(of: a))
        try Data([2]).write(to: store.url(of: b))
        let failed = TakeID()
        try Data([3]).write(to: store.url(of: failed))
        try store.markFailed(failed)
        #expect(Set(try store.orphans().map(\.lastPathComponent)) == [store.url(of: a).lastPathComponent, store.url(of: b).lastPathComponent])
    }

    @Test func aCafNotNamedForATakeIsUnrecognised() throws {
        let stray = folder.url.appendingPathComponent("x.caf")
        try Data([1]).write(to: stray)
        let thrown = #expect(throws: TakeStoreError.self) { try store.markOrphansFailedOldestFirst() }
        guard case .unrecognisedTake(let url)? = thrown else {
            Issue.record("expected unrecognisedTake, got \(String(describing: thrown))")
            return
        }
        #expect(url.lastPathComponent == stray.lastPathComponent)
    }

    @Test func orphansAreMarkedFailedOldestFirstSoTheNewestIsKept() throws {
        let a = TakeID()
        let b = TakeID()
        try Data([1]).write(to: store.url(of: a))
        try Data([2]).write(to: store.url(of: b))
        let now = Date()
        try FileManager.default.setAttributes([.modificationDate: now.addingTimeInterval(-60)], ofItemAtPath: store.url(of: a).path)
        try FileManager.default.setAttributes([.modificationDate: now], ofItemAtPath: store.url(of: b).path)
        #expect(try store.markOrphansFailedOldestFirst() == 2)
        #expect(try store.failedTake()?.lastPathComponent == store.failedTakeURL(forTakeAt: store.url(of: b)).lastPathComponent)
        #expect(try store.orphans().isEmpty)
    }

    @Test func isWrittenFollowsTheFileOnDisk() throws {
        let id = TakeID()
        #expect(!store.isWritten(id))
        try Data([1]).write(to: store.url(of: id))
        #expect(store.isWritten(id))
        try store.discard(id)
        #expect(!store.isWritten(id))
    }

    @Test func isWrittenFollowsTheFailedTakeOnDisk() throws {
        let id = TakeID()
        let failedURL = store.failedTakeURL(forTakeAt: store.url(of: id))
        #expect(!store.isWritten(failedTakeAt: failedURL))
        try Data([1]).write(to: store.url(of: id))
        try store.markFailed(id)
        #expect(store.isWritten(failedTakeAt: failedURL))
    }

    @Test func markFailedOnMissingTakeThrowsAndKeepsExistingFailedTake() throws {
        let a = TakeID()
        try Data([1]).write(to: store.url(of: a))
        try store.markFailed(a)
        let failedA = try #require(try store.failedTake())

        #expect(throws: (any Error).self) { try store.markFailed(TakeID()) }
        #expect(throws: (any Error).self) { try store.markFailed(a) }

        #expect(try store.failedTake() == failedA)
        #expect(FileManager.default.fileExists(atPath: failedA.path))
    }

    @Test func discardFailedTakeRemovesItWhileStillFailed() throws {
        let a = TakeID()
        try Data([1]).write(to: store.url(of: a))
        try store.markFailed(a)
        let failed = try #require(try store.failedTake())

        try store.discardFailedTake(at: failed)

        #expect(try store.failedTake() == nil)
    }

    @Test func discardFailedTakeOfSupersededFileLeavesNewerFailedTake() throws {
        let a = TakeID()
        let b = TakeID()
        try Data([1]).write(to: store.url(of: a))
        try Data([2]).write(to: store.url(of: b))
        try store.markFailed(a)
        let failedA = try #require(try store.failedTake())
        try store.markFailed(b)
        let failedB = try #require(try store.failedTake())

        try store.discardFailedTake(at: failedA)

        #expect(try store.failedTake() == failedB)
        #expect(FileManager.default.fileExists(atPath: failedB.path))
    }

    @Test func discardFailedTakeRefusesAFileThatIsNotTheFailedTake() throws {
        let a = TakeID()
        let url = store.url(of: a)
        try Data([1]).write(to: url)

        #expect(throws: TakeStoreError.notTheFailedTake(url)) { try store.discardFailedTake(at: url) }
        #expect(FileManager.default.fileExists(atPath: url.path))
    }
}
