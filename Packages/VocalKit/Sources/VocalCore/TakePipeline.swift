import Foundation

@MainActor
final class TakePipeline {
    private struct QueuedTake: Sendable {
        let fileURL: URL
        let target: FocusTarget?
        let secureInput: Bool
        let origin: TakeOrigin

        var recordedID: TakeID? {
            switch origin {
            case .recorded(let id, _): id
            case .retried: nil
            }
        }
    }

    private struct TakeEnding: Error {
        let audio: AudioDisposal
        let conclusion: TakeConclusion
    }

    private struct HeardText {
        let text: String
        let words: Int
    }

    weak var delegate: (any TakePipelineDelegate)?
    private(set) var retryQueued = false

    private let focus: any FocusTracker
    private let history: DictationHistory
    private let secureInput: any SecureInputProbe
    private let transcription: TakeTranscription
    private let landing: TextLanding
    private let filing: TakeFiling
    private let queue: AsyncStream<QueuedTake>.Continuation

    init(transcriber: any Transcriber, focus: any FocusTracker, inserter: any TextInserter, history: DictationHistory,
         secureInput: any SecureInputProbe, store: TakeStore, permissions: any PermissionChecking,
         sleep: @escaping @Sendable (Duration) async throws -> Void) {
        self.focus = focus
        self.history = history
        self.secureInput = secureInput
        transcription = TakeTranscription(transcriber: transcriber)
        landing = TextLanding(focus: focus, inserter: inserter, permissions: permissions, sleep: sleep)
        filing = TakeFiling(store: store)
        let (stream, continuation) = AsyncStream.makeStream(of: QueuedTake.self)
        queue = continuation
        Task { [weak self] in
            for await item in stream {
                guard let self else { return }
                await self.process(item)
            }
        }
    }

    deinit {
        queue.finish()
    }

    func enqueueRecorded(_ take: Take, finalised: Task<RecorderOutcome, Never>) {
        enqueue(QueuedTake(fileURL: take.fileURL, target: take.target, secureInput: take.secureInput,
                           origin: .recorded(take.id, finalised: finalised)))
    }

    func enqueueRetry(of fileURL: URL) {
        retryQueued = true
        enqueue(QueuedTake(fileURL: fileURL, target: focus.frontmost(), secureInput: secureInput.isActive(), origin: .retried))
    }

    func reinsert(_ text: String) async -> PillState {
        let target = LandingTarget.frontmost
        do {
            return try await landing.land(text, words: wordCount(text), to: target)
        } catch {
            return .jam(target.jamWhenLandingThrows)
        }
    }

    func keepFailedIfWritten(_ take: Take, reason: JamReason) {
        guard filing.isWritten(take.id) else {
            delegate?.settle(.jam(reason))
            return
        }
        do {
            try filing.markFailed(take.id)
        } catch {
            delegate?.settle(.jam(.storageFailed))
            return
        }
        delegate?.refreshRestingAndSettle(.showing(.jam(reason)))
    }

    func discardIfWritten(_ take: Take, reason: JamReason) {
        if filing.isWritten(take.id) {
            do {
                try filing.discard(take.id)
            } catch {
                delegate?.settle(.jam(.storageFailed))
                return
            }
        }
        delegate?.settle(.jam(reason))
    }

    private func enqueue(_ item: QueuedTake) {
        delegate?.takeQueued(showing: .reading(progress: nil, take: item.recordedID))
        queue.yield(item)
    }

    private func process(_ item: QueuedTake) async {
        let ending: TakeEnding
        do throws(TakeEnding) {
            try await requireWrittenAudio(of: item)
            let heard = try await heardText(of: item)
            let outcome = try await land(heard, for: item)
            try await remember(heard.text, landed: outcome, for: item)
            ending = TakeEnding(audio: .discard, conclusion: .showing(outcome))
        } catch {
            ending = error
        }
        conclude(item, ending)
    }

    private func requireWrittenAudio(of item: QueuedTake) async throws(TakeEnding) {
        switch item.origin {
        case .recorded(let id, let finalised):
            switch await finalised.value {
            case .finalised:
                return
            case .startFailed:
                throw TakeEnding(audio: filing.disposalIfWritten(id), conclusion: .showing(.jam(.micUnavailable)))
            case .stopFailed:
                throw TakeEnding(audio: filing.disposalIfWritten(id), conclusion: .showing(.jam(.micDisconnected)))
            }
        case .retried:
            guard filing.isWritten(failedTakeAt: item.fileURL) else {
                throw TakeEnding(audio: .untouched, conclusion: .resting)
            }
        }
    }

    private func heardText(of item: QueuedTake) async throws(TakeEnding) -> HeardText {
        let text: String
        do {
            text = try await transcription.text(of: item.fileURL) { [weak self] progress in
                self?.delegate?.present(.reading(progress: progress, take: item.recordedID))
            }
        } catch TranscriberError.modelMissing {
            throw TakeEnding(audio: .keep, conclusion: .showing(.jam(.modelMissing)))
        } catch {
            throw TakeEnding(audio: .keep, conclusion: .showing(.jam(.transcriptionFailed)))
        }
        let words = wordCount(text)
        guard words > 0 else {
            throw TakeEnding(audio: .discard, conclusion: .showing(.nothingHeard))
        }
        return HeardText(text: text, words: words)
    }

    private func land(_ heard: HeardText, for item: QueuedTake) async throws(TakeEnding) -> PillState {
        let target = LandingTarget.recordedFor(item.target)
        do {
            return try await landing.land(heard.text, words: heard.words, to: target)
        } catch {
            throw TakeEnding(audio: .keep, conclusion: .showing(.jam(target.jamWhenLandingThrows)))
        }
    }

    private func remember(_ text: String, landed outcome: PillState, for item: QueuedTake) async throws(TakeEnding) {
        if item.secureInput {
            await history.forgetUntyped()
            return
        }
        do {
            if outcome.wasTyped {
                try await history.keep(text, app: item.target?.bundleID)
            } else {
                try await history.keepUntyped(text, app: item.target?.bundleID)
            }
        } catch {
            throw TakeEnding(audio: .discard, conclusion: .showing(.jam(.storageFailed)))
        }
    }

    private func conclude(_ item: QueuedTake, _ ending: TakeEnding) {
        if case .retried = item.origin { retryQueued = false }
        delegate?.takeLeftQueue()
        do {
            try filing.dispose(ending.audio, of: item.origin, at: item.fileURL)
        } catch {
            delegate?.refreshRestingAndSettle(.showing(.jam(.storageFailed)))
            return
        }
        delegate?.refreshRestingAndSettle(ending.conclusion)
    }
}
