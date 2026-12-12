import AppKit
import Carbon.HIToolbox
import Foundation
import Testing
import VocalCore
@testable import VocalSystem

private let vocalSource = "io.github.vocal.Vocal"
private let shortWait: Duration = .milliseconds(50)

private final class UnproducibleData: NSObject, NSPasteboardItemDataProvider {
    func pasteboard(_ pasteboard: NSPasteboard?, item: NSPasteboardItem, provideDataForType type: NSPasteboard.PasteboardType) {}
}

private final class ClipboardAtEachSleep: @unchecked Sendable {
    private let pasteboard: NSPasteboard
    private let lock = NSLock()
    private var seen: [(duration: Duration, clipboard: String?)] = []

    init(pasteboard: NSPasteboard) {
        self.pasteboard = pasteboard
    }

    var sleeps: [Duration] { lock.withLock { seen.map(\.duration) } }
    var clipboards: [String?] { lock.withLock { seen.map(\.clipboard) } }

    func sleep(_ duration: Duration) async throws {
        let clipboard = pasteboard.string(forType: .string)
        lock.withLock { seen.append((duration, clipboard)) }
        try await Task.sleep(for: duration)
    }
}

private struct FailingPoster: KeyEventPosting {
    func post(keyCode: CGKeyCode, keyDown: Bool, flags: CGEventFlags) throws {
        throw TextInsertionError.keyEventCreationFailed
    }
}

private final class RecordingSleep: @unchecked Sendable {
    private let lock = NSLock()
    private var total: Duration = .zero

    var slept: Duration { lock.withLock { total } }

    func sleep(_ duration: Duration) async throws {
        lock.withLock { total += duration }
        try await Task.sleep(for: duration)
    }
}

@MainActor private func inserter(_ pasteboard: NSPasteboard, poster: KeyEventPosting, readWait: Duration = .seconds(3),
                                 allowsSilentRead: @escaping @Sendable (NSPasteboard) -> Bool = PasteboardAccessState.allowsSilentRead,
                                 sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }) -> PasteboardInserter {
    PasteboardInserter(pasteboard: pasteboard, poster: poster, source: vocalSource, readWait: readWait,
                       allowsSilentRead: allowsSilentRead, sleep: sleep)
}

@Suite(.timeLimit(.minutes(1))) @MainActor struct PasteboardInserterTests {
    @Test func theClipboardComesBackNoSoonerThanOneCheckAfterTheRead() async throws {
        let pasteboard = namedPasteboard()
        defer { pasteboard.releaseGlobally() }
        try copyStringAndImage(to: pasteboard)
        let before = try contents(of: pasteboard)
        let app = TargetApp(pasteboard: pasteboard)
        let sleeps = ClipboardAtEachSleep(pasteboard: pasteboard)

        #expect(try await inserter(pasteboard, poster: app, sleep: sleeps.sleep).type("dictated words") == .taken)

        #expect(app.pasted == ["dictated words"])
        #expect(sleeps.sleeps == [PasteboardInserter.readPoll])
        #expect(sleeps.clipboards == ["dictated words"])
        #expect(try contents(of: pasteboard) == before)
    }

    @Test func afterATakenPasteThePreviousClipboardComesBackExactly() async throws {
        let pasteboard = namedPasteboard()
        defer { pasteboard.releaseGlobally() }
        try copyStringAndImage(to: pasteboard)
        let before = try contents(of: pasteboard)
        let app = TargetApp(pasteboard: pasteboard)

        #expect(try await inserter(pasteboard, poster: app).type("dictated words") == .taken)

        #expect(app.pasted == ["dictated words"])
        #expect(before.count == 2)
        #expect(try contents(of: pasteboard) == before)
    }

    @Test func aReadBeforeCommandVDoesNotCount() async throws {
        let pasteboard = namedPasteboard()
        defer { pasteboard.releaseGlobally() }
        try copyStringAndImage(to: pasteboard)
        let before = try contents(of: pasteboard)
        let app = TargetApp(pasteboard: pasteboard)
        let vocal = inserter(pasteboard, poster: app)

        let staged = try vocal.stage("dictated words")
        #expect(pasteboard.string(forType: .string) == "dictated words")
        #expect(try await vocal.paste(staged) == .taken)

        #expect(app.pasted == ["dictated words"])
        #expect(try contents(of: pasteboard) == before)
    }

    @Test func aPasteReadOnlyBeforeCommandVIsNotTaken() async throws {
        let pasteboard = namedPasteboard()
        defer { pasteboard.releaseGlobally() }
        try copyStringAndImage(to: pasteboard)
        let before = try contents(of: pasteboard)
        let nobody = TargetApp(pasteboard: pasteboard, takesPaste: false)
        let vocal = inserter(pasteboard, poster: nobody, readWait: shortWait)

        let staged = try vocal.stage("read only early")
        #expect(pasteboard.string(forType: .string) == "read only early")
        #expect(try await vocal.paste(staged) == .ignored)

        #expect(try contents(of: pasteboard) == before)
    }

    @Test func aPasteNobodyTakesIsIgnoredAfterTheWaitAndStillPutsTheClipboardBack() async throws {
        let pasteboard = namedPasteboard()
        defer { pasteboard.releaseGlobally() }
        try copyStringAndImage(to: pasteboard)
        let before = try contents(of: pasteboard)
        let sleep = RecordingSleep()
        let app = TargetApp(pasteboard: pasteboard, takesPaste: false)

        #expect(try await inserter(pasteboard, poster: app, readWait: shortWait, sleep: sleep.sleep).type("nobody took it") == .ignored)

        #expect(sleep.slept == shortWait)
        #expect(app.events.count == 2)
        #expect(try contents(of: pasteboard) == before)
    }

    @Test func ifThePersonCopiesSomethingNewBeforePutBackTheirCopyStays() async throws {
        let pasteboard = namedPasteboard()
        defer { pasteboard.releaseGlobally() }
        try copyStringAndImage(to: pasteboard)
        let app = TargetApp(pasteboard: pasteboard) { pasteboard in
            pasteboard.clearContents()
            pasteboard.setString("copied meanwhile", forType: .string)
        }

        #expect(try await inserter(pasteboard, poster: app).type("dictated words") == .taken)

        #expect(app.pasted == ["dictated words"])
        #expect(try contents(of: pasteboard) == [[NSPasteboard.PasteboardType.string.rawValue: Data("copied meanwhile".utf8)]])
    }

    @Test func theDictationCarriesTransientAndAutoGeneratedMarkersAndTheSource() async throws {
        let pasteboard = namedPasteboard()
        defer { pasteboard.releaseGlobally() }
        try copyStringAndImage(to: pasteboard)
        let app = TargetApp(pasteboard: pasteboard)
        let vocal = inserter(pasteboard, poster: app)

        let staged = try vocal.stage("marked words")
        let items = try #require(pasteboard.pasteboardItems)
        #expect(items.count == 1)
        let item = try #require(items.first)
        #expect(Set(item.types.map(\.rawValue)) == [
            NSPasteboard.PasteboardType.string.rawValue,
            "org.nspasteboard.TransientType",
            "org.nspasteboard.AutoGeneratedType",
            "org.nspasteboard.source",
        ])
        #expect(item.data(forType: NSPasteboard.PasteboardType("org.nspasteboard.TransientType")) == Data())
        #expect(item.data(forType: NSPasteboard.PasteboardType("org.nspasteboard.AutoGeneratedType")) == Data())
        #expect(item.string(forType: NSPasteboard.PasteboardType("org.nspasteboard.source")) == vocalSource)

        #expect(try await vocal.paste(staged) == .taken)
        #expect(app.pasted == ["marked words"])
    }

    @Test func whenThePersonCopiesDuringTheWaitItStopsAtOnceUntypedAndTheirCopyStays() async throws {
        let pasteboard = namedPasteboard()
        defer { pasteboard.releaseGlobally() }
        try copyStringAndImage(to: pasteboard)
        let sleep = RecordingSleep()
        let app = TargetApp(pasteboard: pasteboard, takesPaste: false) { pasteboard in
            pasteboard.clearContents()
            pasteboard.setString("copied meanwhile", forType: .string)
        }

        #expect(try await inserter(pasteboard, poster: app, sleep: sleep.sleep).type("dictated words") == .ignored)

        #expect(sleep.slept == .zero)
        #expect(try contents(of: pasteboard) == [[NSPasteboard.PasteboardType.string.rawValue: Data("copied meanwhile".utf8)]])
    }

    @Test func aTypeNobodyCanProduceIsLeftOutAndTheRestComesBack() async throws {
        let pasteboard = namedPasteboard()
        defer { pasteboard.releaseGlobally() }
        let words = NSPasteboardItem()
        #expect(words.setString("what I had copied", forType: .string))
        let unproducible = NSPasteboardItem()
        #expect(unproducible.setDataProvider(UnproducibleData(), forTypes: [NSPasteboard.PasteboardType("com.example.unproducible")]))
        pasteboard.clearContents()
        #expect(pasteboard.writeObjects([words, unproducible]))
        let app = TargetApp(pasteboard: pasteboard)

        #expect(try await inserter(pasteboard, poster: app).type("dictated words") == .taken)

        #expect(app.pasted == ["dictated words"])
        #expect(try contents(of: pasteboard) == [[NSPasteboard.PasteboardType.string.rawValue: Data("what I had copied".utf8)]])
    }

    @Test func copyLeavesPlainTextWithNoMarkers() throws {
        let pasteboard = namedPasteboard()
        defer { pasteboard.releaseGlobally() }
        try copyStringAndImage(to: pasteboard)
        let vocal = inserter(pasteboard, poster: TargetApp(pasteboard: pasteboard))

        try vocal.copy("first")
        try vocal.copy("second")

        #expect(try contents(of: pasteboard) == [[NSPasteboard.PasteboardType.string.rawValue: Data("second".utf8)]])
    }

    @Test func typeReturnsOnlyAfterThePutBack() async throws {
        let pasteboard = namedPasteboard()
        defer { pasteboard.releaseGlobally() }
        try copyStringAndImage(to: pasteboard)
        let before = try contents(of: pasteboard)
        let app = TargetApp(pasteboard: pasteboard, readTiming: .gated)
        let vocal = inserter(pasteboard, poster: app)

        let typing = Task { try await vocal.type("read a moment later") }
        while !app.keyDownPosted { await Task.yield() }
        app.releaseRead()
        let taken = try await typing.value

        #expect(try contents(of: pasteboard) == before)
        #expect(taken == .taken)
        #expect(app.pasted == ["read a moment later"])
    }

    @Test func accessBehaviorAskSkipsSaveAndPutBack() async throws {
        let pasteboard = namedPasteboard()
        defer { pasteboard.releaseGlobally() }
        try copyStringAndImage(to: pasteboard)
        let app = TargetApp(pasteboard: pasteboard)

        #expect(try await inserter(pasteboard, poster: app, allowsSilentRead: { _ in false }).type("left on the clipboard") == .taken)

        #expect(app.pasted == ["left on the clipboard"])
        let items = try #require(pasteboard.pasteboardItems)
        #expect(items.count == 1)
        #expect(pasteboard.string(forType: .string) == "left on the clipboard")
        #expect(pasteboard.data(forType: .png) == nil)
    }

    @Test(arguments: ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType"])
    func aClipboardMarkedConcealedOrTransientIsNeitherSavedNorPutBack(marker: String) async throws {
        let pasteboard = namedPasteboard()
        defer { pasteboard.releaseGlobally() }
        let password = NSPasteboardItem()
        #expect(password.setString("hunter2", forType: .string))
        #expect(password.setData(Data(), forType: NSPasteboard.PasteboardType(marker)))
        let other = NSPasteboardItem()
        #expect(other.setString("something else", forType: .string))
        pasteboard.clearContents()
        #expect(pasteboard.writeObjects([other, password]))
        let app = TargetApp(pasteboard: pasteboard)

        #expect(try await inserter(pasteboard, poster: app).type("dictated words") == .taken)

        #expect(app.pasted == ["dictated words"])
        let items = try #require(pasteboard.pasteboardItems)
        #expect(items.count == 1)
        #expect(pasteboard.string(forType: .string) == "dictated words")
    }

    @Test func typePostsCommandVDownThenUp() async throws {
        let pasteboard = namedPasteboard()
        defer { pasteboard.releaseGlobally() }
        let app = TargetApp(pasteboard: pasteboard)

        #expect(try await inserter(pasteboard, poster: app).type("typed words") == .taken)

        let v = CGKeyCode(kVK_ANSI_V)
        #expect(app.events == [
            .init(keyCode: v, keyDown: true, flags: .maskCommand),
            .init(keyCode: v, keyDown: false, flags: .maskCommand),
        ])
    }

    @Test func typeSurfacesPosterFailureAndStillPutsTheClipboardBack() async throws {
        let pasteboard = namedPasteboard()
        defer { pasteboard.releaseGlobally() }
        try copyStringAndImage(to: pasteboard)
        let before = try contents(of: pasteboard)
        let vocal = inserter(pasteboard, poster: FailingPoster())

        await #expect(throws: TextInsertionError.keyEventCreationFailed) {
            try await vocal.type("never posted")
        }
        #expect(try contents(of: pasteboard) == before)
    }
}
