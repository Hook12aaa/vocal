import Foundation
import os
import Testing
import TestFixtures
import VocalCore

struct FakeFailure: Error, Equatable {}

let placeholderAudio = Data("RIFF".utf8)

func seedFailedTake(in store: TakeStore) throws -> URL {
    let earlier = TakeID()
    try placeholderAudio.write(to: store.url(of: earlier))
    try store.markFailed(earlier)
    return store.failedTakeURL(forTakeAt: store.url(of: earlier))
}

actor FakeRecorder: Recorder {
    private(set) var startedURLs: [URL] = []
    private(set) var stopCount = 0
    private var onInterruption: (@Sendable (RecorderInterruption) -> Void)?
    private var onFrame: (@Sendable (SignalFrame) -> Void)?
    private let starts = CallCounter()
    private let stops = CallCounter()
    private let failStart: Bool
    private let failStop: Bool
    private let holdsStart: Bool
    private var inputRunning = false
    private var heldStart: CheckedContinuation<Void, Never>?

    init(failStart: Bool = false, failStop: Bool = false, holdsStart: Bool = false) {
        self.failStart = failStart
        self.failStop = failStop
        self.holdsStart = holdsStart
    }

    func start(writingTo url: URL, onFrame: @escaping @Sendable (SignalFrame) -> Void,
               onInterruption: @escaping @Sendable (RecorderInterruption) -> Void) async throws {
        if failStart { throw FakeFailure() }
        try placeholderAudio.write(to: url)
        startedURLs.append(url)
        self.onInterruption = onInterruption
        self.onFrame = onFrame
        await starts.increment()
        if holdsStart, !inputRunning {
            await withCheckedContinuation { heldStart = $0 }
        }
    }

    func confirmInputRunning() {
        inputRunning = true
        heldStart?.resume()
        heldStart = nil
    }

    func stop() async throws {
        stopCount += 1
        await stops.increment()
        if failStop { throw FakeFailure() }
    }

    func waitForStarts(_ count: Int) async throws -> [URL] {
        try await starts.waitFor(count)
        return startedURLs
    }

    func waitForStops(_ count: Int) async throws {
        try await stops.waitFor(count)
    }

    func interrupt(_ reason: RecorderInterruption) throws {
        let handler = try #require(onInterruption)
        handler(reason)
    }

    func emit(_ frame: SignalFrame) throws {
        let handler = try #require(onFrame)
        handler(frame)
    }
}

actor FakeTranscriber: Transcriber {
    private var scripted: [URL: [Result<String, any Error>]] = [:]
    private var held: [URL: CheckedContinuation<String, any Error>] = [:]
    private(set) var calls: [URL] = []
    private var progressHandlers: [@Sendable (Double?) -> Void] = []
    private let callCounter = CallCounter()

    func transcribe(fileURL: URL, progress: @escaping @Sendable (Double?) -> Void) async throws -> String {
        calls.append(fileURL)
        progressHandlers.append(progress)
        await callCounter.increment()
        if var outcomes = scripted[fileURL], !outcomes.isEmpty {
            let outcome = outcomes.removeFirst()
            scripted[fileURL] = outcomes
            return try outcome.get()
        }
        return try await withCheckedThrowingContinuation { held[fileURL] = $0 }
    }

    func resolve(_ fileURL: URL, with outcome: Result<String, any Error>) {
        if let continuation = held.removeValue(forKey: fileURL) {
            continuation.resume(with: outcome)
        } else {
            scripted[fileURL, default: []].append(outcome)
        }
    }

    func reportProgress(_ fraction: Double?, call: Int) {
        progressHandlers[call](fraction)
    }

    func waitForCalls(_ count: Int) async throws -> [URL] {
        try await callCounter.waitFor(count)
        return calls
    }
}

final class FakeFocus: FocusTracker {
    private let answers: OSAllocatedUnfairLock<[FocusTarget?]>

    init(_ answers: [FocusTarget?]) {
        self.answers = OSAllocatedUnfairLock(initialState: answers)
    }

    func frontmost() -> FocusTarget? {
        let next: FocusTarget?? = answers.withLock { $0.isEmpty ? nil : $0.removeFirst() }
        guard let next else {
            Issue.record("frontmost() called more times than scripted")
            return nil
        }
        return next
    }

    var unconsumed: Int { answers.withLock { $0.count } }
}

enum InsertEvent: Equatable {
    case copy(String)
    case type(String)
    case settled(Duration)
}

final class FakeInserter: TextInserter {
    private let events = OSAllocatedUnfairLock<[InsertEvent]>(initialState: [])
    private let failCopy: Bool
    private let failType: Bool
    private let pasteOutcome: PasteOutcome
    private let holdingType: HeldSleeps?

    init(failCopy: Bool = false, failType: Bool = false, pasteOutcome: PasteOutcome = .taken, holdingType: HeldSleeps? = nil) {
        self.failCopy = failCopy
        self.failType = failType
        self.pasteOutcome = pasteOutcome
        self.holdingType = holdingType
    }

    @MainActor func copy(_ text: String) throws {
        if failCopy { throw FakeFailure() }
        events.withLock { $0.append(.copy(text)) }
    }

    @MainActor func type(_ text: String) async throws -> PasteOutcome {
        if failType { throw FakeFailure() }
        events.withLock { $0.append(.type(text)) }
        await holdingType?.sleep(.zero)
        return pasteOutcome
    }

    func note(_ event: InsertEvent) {
        events.withLock { $0.append(event) }
    }

    var log: [InsertEvent] { events.withLock { $0 } }
}

final class FakeSecureInput: SecureInputProbe {
    private let active: OSAllocatedUnfairLock<Bool>

    init(active: Bool) {
        self.active = OSAllocatedUnfairLock(initialState: active)
    }

    func isActive() -> Bool {
        active.withLock { $0 }
    }

    func set(active: Bool) {
        self.active.withLock { $0 = active }
    }
}

final class ChangeCount: Sendable {
    private let current = OSAllocatedUnfairLock(initialState: 0)

    var value: Int { current.withLock { $0 } }

    func increment() {
        current.withLock { $0 += 1 }
    }
}

final class FakeRetention: Sendable {
    private let current: OSAllocatedUnfairLock<Retention>

    init(_ retention: Retention) {
        current = OSAllocatedUnfairLock(initialState: retention)
    }

    var value: Retention { current.withLock { $0 } }

    func set(_ retention: Retention) {
        current.withLock { $0 = retention }
    }
}

struct FakePermissions: PermissionChecking {
    var micGranted: Bool
    var typingGranted: Bool
}

struct FakeModel: ModelReadiness {
    var modelInstalled: Bool
}

struct FixedClock: DateProviding {
    let date: Date

    func now() -> Date { date }
}

final class SettableClock: DateProviding, Sendable {
    private let milliseconds = OSAllocatedUnfairLock(initialState: Int64(0))

    func now() -> Date {
        Date(timeIntervalSince1970: Double(milliseconds.withLock { $0 }) / 1000)
    }

    func set(milliseconds: Int64) {
        self.milliseconds.withLock { $0 = milliseconds }
    }
}
