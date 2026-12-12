import Foundation
import Testing
import VocalCore
@testable import TapeUI

@MainActor
@Suite struct PillSizeTests {
    private let takeA = TakeID()
    private let takeB = TakeID()

    @Test func deckFrameHugsTheBodyOnItsCentre() {
        #expect(DeckGeometry.frame.width - DeckGeometry.body.width <= 6)
        #expect(abs(DeckGeometry.frame.midX - DeckGeometry.body.midX) < 1e-9)
    }

    @Test func deckBottomIsTheSameInEveryLayout() {
        let deckBottom = PillView.deckBottomInset
        #expect(deckBottom == 7)
        #expect(PillFrame.labelled.maxY == PillFrame.deck.maxY)
        let idleBodyHeight = DeckGeometry.body.height * DeckGeometry.idleScale
        #expect(PillFrame.idle.height >= deckBottom + idleBodyHeight)
        #expect(PillFrame.idle.width >= DeckGeometry.body.width * DeckGeometry.idleScale)
        #expect(abs(DeckGeometry.body.width * DeckGeometry.idleScale - 64) < 1e-9)
    }

    @Test func renderedSizeMatchesDeclaredSizeInEveryState() {
        let frame = SignalFrame.flat(0.5)
        let states: [PillState] = [
            .idle, .listening(frame, takeStartedAt: PillFixtures.start, take: takeA), .reading(progress: 0.5, take: takeA), .reading(progress: nil, take: nil),
            .starting(take: takeB), .notice(.switchedToBuiltInMic, frame: nil),
            .landed(words: 24, typed: true), .landed(words: 24, typed: false), .nothingHeard,
            .jam(.micAccessOff), .jam(.typingAccessOff), .jam(.modelMissing), .jam(.micUnavailable),
            .jam(.micDisconnected), .jam(.transcriptionFailed), .jam(.storageFailed),
        ]
        for state in states {
            let vm = PillFixtures.model()
            vm.apply(.listening(frame, takeStartedAt: PillFixtures.start, take: takeA))
            vm.apply(state)
            let rendered = hosted(PillView(model: vm, frozenAt: PillFixtures.start.addingTimeInterval(10), reduceMotion: false)).fittingSize
            let declared = PillView.size(for: state)
            #expect(rendered == declared, "\(state)")
        }
    }

    @Test func largestSizeHoldsEveryLayout() {
        let frame = SignalFrame.flat(0.5)
        let states: [PillState] = [.idle, .starting(take: TakeID()), .listening(frame, takeStartedAt: .now, take: TakeID()),
                                   .reading(progress: nil, take: nil), .landed(words: 2, typed: true), .nothingHeard,
                                   .jam(.storageFailed), .notice(.switchedToBuiltInMic, frame: nil)]
        for state in states {
            let size = PillView.size(for: state)
            #expect(size.width <= PillView.largestSize.width && size.height <= PillView.largestSize.height, "\(state)")
        }
    }
}
