import Combine
import Foundation

@MainActor
public final class DictationController: ObservableObject {
    @Published public private(set) var state: PillState = .idle
    @Published public private(set) var pendingCount = 0
    @Published public private(set) var resting: PillState = .idle

    private struct Recording {
        let take: Take
        let started: Task<Void, any Error>
        var inputRunning = false
        var latestFrame: SignalFrame

        var liveState: PillState {
            inputRunning ? .listening(latestFrame, takeStartedAt: take.startedAt, take: take.id) : .starting(take: take.id)
        }
    }

    public static let noticeHold: Duration = .milliseconds(2_400)
    private static let silence = SignalFrame(level: 0, bands: Array(repeating: 0, count: SignalFrame.bandCount))

    private let recorder: any Recorder
    private let focus: any FocusTracker
    private let secureInput: any SecureInputProbe
    private let store: TakeStore
    private let permissions: any PermissionChecking
    private let model: any ModelReadiness
    private let clock: any DateProviding
    private let pipeline: TakePipeline
    private let notices: NoticeHold

    private var recording: Recording?
    private var lastRecorderOperation: Task<Void, Never>?
    private var unsettledOutcome: PillState?

    public init(recorder: any Recorder, transcriber: any Transcriber, focus: any FocusTracker,
                inserter: any TextInserter, history: DictationHistory, secureInput: any SecureInputProbe, store: TakeStore, permissions: any PermissionChecking, model: any ModelReadiness,
                clock: any DateProviding, sleep: @escaping @Sendable (Duration) async throws -> Void) {
        self.recorder = recorder
        self.focus = focus
        self.secureInput = secureInput
        self.store = store
        self.permissions = permissions
        self.model = model
        self.clock = clock
        pipeline = TakePipeline(transcriber: transcriber, focus: focus, inserter: inserter, history: history,
                                secureInput: secureInput, store: store, permissions: permissions, sleep: sleep)
        notices = NoticeHold(lasting: Self.noticeHold, sleep: sleep)
        pipeline.delegate = self
        rest()
    }

    public func toggle() {
        if let recording {
            stop(recording)
        } else {
            startRecording()
        }
    }

    public var isRecording: Bool {
        recording != nil
    }

    public var hasUnfinishedTakes: Bool {
        recording != nil || pendingCount > 0
    }

    public func finishTakes() async {
        if let recording { stop(recording) }
        await lastRecorderOperation?.value
        for await count in $pendingCount.values where count == 0 { return }
    }

    public func reinsert(_ text: String) async {
        settle(await pipeline.reinsert(text))
    }

    public func report(_ reason: JamReason) {
        refreshRestingAndSettle(.showing(.jam(reason)))
    }

    public func setupFinished() {
        clear(.modelMissing)
    }

    public func accessGranted(_ permission: Permission) {
        switch permission {
        case .mic: clear(.micAccessOff)
        case .typing: clear(.typingAccessOff)
        }
    }

    public func retryFailedTake() {
        guard !pipeline.retryQueued else { return }
        let failed: URL?
        do {
            failed = try store.failedTake()
        } catch {
            settle(.jam(.storageFailed))
            return
        }
        guard let failed else {
            clear(.transcriptionFailed)
            clear(.micDisconnected)
            return
        }
        pipeline.enqueueRetry(of: failed)
    }

    private func clear(_ reason: JamReason) {
        let message = PillState.jam(reason)
        if unsettledOutcome == message { unsettledOutcome = nil }
        guard recording == nil, state == message else { return }
        rest()
    }

    private func rest() {
        refreshResting()
        state = resting
    }

    private func refreshResting() {
        do {
            resting = try store.failedTake() == nil ? .idle : .jam(.transcriptionFailed)
        } catch {
            resting = .jam(.storageFailed)
        }
    }

    private func startRecording() {
        guard permissions.micGranted else {
            settle(.jam(.micAccessOff))
            return
        }
        guard model.modelInstalled else {
            settle(.jam(.modelMissing))
            return
        }
        let id = TakeID()
        let take = Take(id: id, fileURL: store.url(of: id), startedAt: clock.now())
        let previous = lastRecorderOperation
        let started = Task { [recorder] in
            await previous?.value
            try await recorder.start(
                writingTo: take.fileURL,
                onFrame: { [weak self] frame in
                    Task { @MainActor in self?.receive(frame, for: id) }
                },
                onInterruption: { [weak self] interruption in
                    Task { @MainActor in self?.interrupted(by: interruption, for: id) }
                })
        }
        lastRecorderOperation = Task { _ = await started.result }
        recording = Recording(take: take, started: started, latestFrame: Self.silence)
        state = .starting(take: id)
        Task {
            switch await started.result {
            case .success: inputRunning(for: id)
            case .failure: startFailed(for: id)
            }
        }
    }

    private func inputRunning(for id: TakeID) {
        guard recording?.take.id == id else { return }
        recording?.inputRunning = true
        showLive()
    }

    private func showLive() {
        guard let recording, notices.notice(over: recording.take.id) == nil else { return }
        state = recording.liveState
    }

    private func stop(_ recording: Recording) {
        self.recording = nil
        var take = recording.take
        take.target = focus.frontmost()
        take.secureInput = secureInput.isActive()
        pipeline.enqueueRecorded(take, finalised: finaliseRecorder(after: recording.started))
    }

    private func finaliseRecorder(after started: Task<Void, any Error>) -> Task<RecorderOutcome, Never> {
        let previous = lastRecorderOperation
        let finalised = Task { [recorder] () -> RecorderOutcome in
            await previous?.value
            guard case .success = await started.result else { return .startFailed }
            do {
                try await recorder.stop()
            } catch {
                return .stopFailed
            }
            return .finalised
        }
        lastRecorderOperation = Task { _ = await finalised.value }
        return finalised
    }

    private func receive(_ frame: SignalFrame, for id: TakeID) {
        guard recording?.take.id == id, recording?.inputRunning == true else { return }
        recording?.latestFrame = frame
        if let notice = notices.notice(over: id) {
            state = .notice(notice, frame: frame)
        } else {
            showLive()
        }
    }

    private func interrupted(by interruption: RecorderInterruption, for id: TakeID) {
        guard let recording, recording.take.id == id else { return }
        switch interruption {
        case .switchedToBuiltInMic:
            show(.switchedToBuiltInMic, over: id)
        case .deviceLost where !recording.inputRunning:
            endBeforeInput(recording)
        case .deviceLost:
            end(recording) { outcome in outcome == .startFailed ? .micUnavailable : .micDisconnected }
        case .writeFailed:
            end(recording) { _ in .storageFailed }
        }
    }

    private func show(_ notice: Notice, over id: TakeID) {
        notices.show(notice, over: id) { self.noticeEnded(over: id) }
        state = .notice(notice, frame: nil)
    }

    private func noticeEnded(over id: TakeID) {
        guard recording?.take.id == id else { return }
        showLive()
    }

    private func end(_ recording: Recording, reason: @escaping @Sendable (RecorderOutcome) -> JamReason) {
        self.recording = nil
        let finalised = finaliseRecorder(after: recording.started)
        Task {
            pipeline.keepFailedIfWritten(recording.take, reason: reason(await finalised.value))
        }
    }

    private func endBeforeInput(_ recording: Recording) {
        self.recording = nil
        let finalised = finaliseRecorder(after: recording.started)
        Task {
            _ = await finalised.value
            pipeline.discardIfWritten(recording.take, reason: .micUnavailable)
        }
    }

    private func startFailed(for id: TakeID) {
        guard let recording, recording.take.id == id else { return }
        self.recording = nil
        pipeline.keepFailedIfWritten(recording.take, reason: .micUnavailable)
    }
}

extension DictationController: TakePipelineDelegate {
    func takeQueued(showing reading: PillState) {
        pendingCount += 1
        present(reading)
    }

    func takeLeftQueue() {
        pendingCount -= 1
    }

    func present(_ newState: PillState) {
        guard recording == nil else { return }
        state = newState
    }

    func settle(_ outcome: PillState) {
        unsettledOutcome = outcome.prevailing(over: unsettledOutcome)
        guard recording == nil else { return }
        if pendingCount == 0, let summary = unsettledOutcome {
            unsettledOutcome = nil
            state = summary
        } else {
            state = outcome
        }
    }

    func refreshRestingAndSettle(_ conclusion: TakeConclusion) {
        refreshResting()
        switch conclusion {
        case .showing(let outcome): settle(outcome)
        case .resting: settle(resting)
        }
    }
}
