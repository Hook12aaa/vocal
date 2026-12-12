import Foundation
import VocalCore

@MainActor
struct PillFaceBuilder {
    static let idleDeck = DeckLook(motion: TapeMotion(), drive: .still, head: .off, lamp: 0, tape: .threaded, queued: 0)
    private static let sweepPeriod = 1.6

    let presented: PillState
    let liveMotion: TapeMotion
    let liveLevel: Double?
    let shown: CutTake
    let queued: Int
    let setupProgress: Double?
    let reversals: Int
    let stateEnteredAt: Date
    let labels: LabelLayoutCache

    func face(at date: Date, reduceMotion: Bool) -> PillFace {
        switch presented {
        case .idle:
            return PillFace(isIdle: true, deck: restingDeck(head: .off, tape: .threaded), lower: .none, reversals: reversals)
        case .starting:
            return face(liveDeck(level: nil, reduceMotion: reduceMotion), lower: .none)
        case .listening(let frame, _, _):
            return face(liveDeck(level: frame.level, reduceMotion: reduceMotion), lower: .none)
        case .notice(let notice, _):
            return face(liveDeck(level: liveLevel, reduceMotion: reduceMotion), lower: .label(labels.layout(PillCopy.message(for: notice))))
        case .reading(let progress, _):
            let head: ReadHead = progress.map { .determinate($0) } ?? .sweep(sweepPhase(at: date))
            return face(cutDeck(head: .read, reduceMotion: reduceMotion), lower: .reading(shown.strip, head))
        case .landed(let words, let typed):
            return face(cutDeck(head: .off, reduceMotion: reduceMotion),
                        lower: .label(labels.layout(PillCopy.landedMessage(words: words, typed: typed))))
        case .missed:
            return face(cutDeck(head: .off, reduceMotion: reduceMotion), lower: .label(labels.layout(PillCopy.missedMessage)))
        case .nothingHeard:
            return face(cutDeck(head: .off, reduceMotion: reduceMotion), lower: .label(labels.layout(PillCopy.nothingHeardMessage)))
        case .jam(let reason):
            if reason == .modelMissing, let fraction = setupProgress {
                return face(restingDeck(head: .read, tape: .threaded), lower: .label(labels.layout(SetupCopy.gettingReady(fraction))))
            }
            return face(restingDeck(head: .error, tape: .slack), lower: .label(labels.layout(PillCopy.message(for: reason))))
        }
    }

    private func face(_ deck: DeckLook, lower: PillFace.Lower) -> PillFace {
        PillFace(isIdle: false, deck: deck, lower: lower, reversals: reversals)
    }

    private func restingDeck(head: HeadLight, tape: TapeRun) -> DeckLook {
        DeckLook(motion: TapeMotion(), drive: .still, head: head, lamp: 0, tape: tape, queued: queued)
    }

    private func liveDeck(level: Double?, reduceMotion: Bool) -> DeckLook {
        guard let level else {
            return DeckLook(motion: liveMotion, drive: .still, head: .off, lamp: 0, tape: .threaded, queued: queued)
        }
        return DeckLook(motion: liveMotion, drive: reduceMotion ? .still : .turningBlurred, head: .rec, lamp: level,
                        tape: .threaded, queued: queued)
    }

    private func cutDeck(head: HeadLight, reduceMotion: Bool) -> DeckLook {
        DeckLook(motion: shown.motion, drive: reduceMotion ? .still : .turning, head: head, lamp: 0, tape: .threaded,
                 queued: queued)
    }

    private func sweepPhase(at date: Date) -> Double {
        date.timeIntervalSince(stateEnteredAt).truncatingRemainder(dividingBy: Self.sweepPeriod) / Self.sweepPeriod
    }
}
