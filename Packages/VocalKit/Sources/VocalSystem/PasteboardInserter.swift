import AppKit
import Carbon.HIToolbox
import OSLog
import VocalCore

@MainActor
public final class PasteboardInserter: TextInserter {
    struct Staged {
        let text: String
        let snapshot: ClipboardSnapshot?
        let promise: PromisedDictation
        let changeCount: Int
    }

    static let readPoll: Duration = .milliseconds(10)
    private static let log = Logger.vocal(.pasteboard)

    private let pasteboard: NSPasteboard
    private let poster: KeyEventPosting
    private let source: String
    private let readWait: Duration
    private let allowsSilentRead: @Sendable (NSPasteboard) -> Bool
    private let sleep: @Sendable (Duration) async throws -> Void

    public init(pasteboard: NSPasteboard = .general, poster: KeyEventPosting = CGEventPoster(), source: String,
                readWait: Duration = .seconds(3),
                allowsSilentRead: @escaping @Sendable (NSPasteboard) -> Bool = PasteboardAccessState.allowsSilentRead,
                sleep: @escaping @Sendable (Duration) async throws -> Void) {
        self.pasteboard = pasteboard
        self.poster = poster
        self.source = source
        self.readWait = readWait
        self.allowsSilentRead = allowsSilentRead
        self.sleep = sleep
    }

    public func copy(_ text: String) throws {
        pasteboard.clearContents()
        guard pasteboard.setString(text, forType: .string) else {
            throw TextInsertionError.pasteboardRefusedString
        }
    }

    public func type(_ text: String) async throws -> PasteOutcome {
        try await paste(try stage(text))
    }

    func stage(_ text: String) throws -> Staged {
        try write(text, keeping: allowsSilentRead(pasteboard) ? snapshot() : nil)
    }

    func paste(_ staged: Staged) async throws -> PasteOutcome {
        var current = staged
        let outcome: Result<PasteOutcome, any Error>
        do {
            while !current.promise.arm() {
                current = try write(current.text, keeping: current.snapshot)
            }
            outcome = .success(try await postCommandV(awaiting: current))
        } catch {
            outcome = .failure(error)
        }
        if let snapshot = current.snapshot, pasteboard.changeCount == current.changeCount {
            putBack(snapshot)
        }
        return try outcome.get()
    }

    private func write(_ text: String, keeping snapshot: ClipboardSnapshot?) throws -> Staged {
        let promise = PromisedDictation(text: text)
        let item = try promise.item(source: source)
        pasteboard.clearContents()
        guard pasteboard.writeObjects([item]) else {
            if let snapshot { putBack(snapshot) }
            throw TextInsertionError.pasteboardRefusedString
        }
        return Staged(text: text, snapshot: snapshot, promise: promise, changeCount: pasteboard.changeCount)
    }

    private func snapshot() -> ClipboardSnapshot? {
        guard !ClipboardSnapshot.asksNotToBeKept(pasteboard) else { return nil }
        guard let snapshot = ClipboardSnapshot.take(pasteboard) else {
            Self.log.error("clipboard items unreadable, it will not be put back")
            return nil
        }
        return snapshot
    }

    private func putBack(_ snapshot: ClipboardSnapshot) {
        do {
            try snapshot.restore(to: pasteboard)
        } catch {
            Self.log.error("clipboard put-back failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func postCommandV(awaiting staged: Staged) async throws -> PasteOutcome {
        let v = CGKeyCode(kVK_ANSI_V)
        try poster.post(keyCode: v, keyDown: true, flags: .maskCommand)
        try poster.post(keyCode: v, keyDown: false, flags: .maskCommand)
        var waited = Duration.zero
        while true {
            if staged.promise.wasReadAfterArmed {
                try await sleep(Self.readPoll)
                return .taken
            }
            if pasteboard.changeCount != staged.changeCount || waited >= readWait { return .ignored }
            try await sleep(Self.readPoll)
            waited += Self.readPoll
        }
    }
}
