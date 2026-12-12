import Foundation
import Testing
import TestFixtures
import VocalCore

let noteX = FocusTarget(bundleID: "com.example.X", pid: 101)
let noteY = FocusTarget(bundleID: "com.example.Y", pid: 202)
let noteZ = FocusTarget(bundleID: "com.example.Z", pid: 303)
let startDate = Date(timeIntervalSince1970: 1_800_000_000)
let silence = SignalFrame(level: 0, bands: Array(repeating: 0, count: SignalFrame.bandCount))
let loud = SignalFrame(level: 0.8, bands: Array(repeating: 0.6, count: SignalFrame.bandCount))
let quiet = SignalFrame(level: 0.2, bands: Array(repeating: 0.1, count: SignalFrame.bandCount))

@MainActor
struct ControllerHarness {
    let controller: DictationController
    let recorder: FakeRecorder
    let transcriber = FakeTranscriber()
    let inserter: FakeInserter
    let focus: FakeFocus
    let store: TakeStore
    let history: DictationHistory
    let historyDirectory: URL
    let secureInput: FakeSecureInput
    let retention = FakeRetention(.oneDay)
    let historyChanges = ChangeCount()
    let folder: TemporaryFolder

    init(focus: [FocusTarget?], micGranted: Bool = true, typingGranted: Bool = true, modelInstalled: Bool = true,
         recorder: FakeRecorder = FakeRecorder(), inserter: FakeInserter = FakeInserter(),
         failedTakeKept: Bool = false, secureInputActive: Bool = false,
         sleep: @escaping @Sendable (Duration) async throws -> Void = { _ in }) throws {
        self.recorder = recorder
        self.inserter = inserter
        folder = try TemporaryFolder()
        store = try TakeStore(root: folder.url)
        historyDirectory = folder.url.appendingPathComponent("History", isDirectory: true)
        if failedTakeKept {
            _ = try seedFailedTake(in: store)
        }
        self.focus = FakeFocus(focus)
        history = try DictationHistory(directory: historyDirectory, clock: FixedClock(date: startDate), retention: { [retention] in retention.value },
                                   onChange: { [historyChanges] in historyChanges.increment() })
        secureInput = FakeSecureInput(active: secureInputActive)
        controller = DictationController(
            recorder: recorder, transcriber: transcriber, focus: self.focus, inserter: inserter,
            history: history, secureInput: secureInput, store: store, permissions: FakePermissions(micGranted: micGranted, typingGranted: typingGranted),
            model: FakeModel(modelInstalled: modelInstalled),
            clock: FixedClock(date: startDate), sleep: sleep)
    }

    func recordTake(number: Int) async throws -> URL {
        controller.toggle()
        let url = try await recorder.waitForStarts(number)[number - 1]
        controller.toggle()
        return url
    }

    func startListening(number: Int) async throws -> (TakeID, URL) {
        controller.toggle()
        guard case .starting(let id) = controller.state else {
            Issue.record("expected starting, got \(controller.state)")
            throw FakeFailure()
        }
        let url = try await recorder.waitForStarts(number)[number - 1]
        try await waitForState(.listening(silence, takeStartedAt: startDate, take: id))
        return (id, url)
    }

    func failBothAttempts(of url: URL) async {
        await transcriber.resolve(url, with: .failure(FakeFailure()))
        await transcriber.resolve(url, with: .failure(FakeFailure()))
    }

    func waitForState(_ expected: PillState) async throws {
        try await eventually { controller.state == expected }
    }

    func waitUntilQueueDrains() async throws {
        try await eventually { controller.pendingCount == 0 }
    }

    func isKeptAsFailed(_ take: URL) throws -> Bool {
        try store.failedTake()?.lastPathComponent == store.failedTakeURL(forTakeAt: take).lastPathComponent
    }
}
