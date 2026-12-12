import Foundation
import Testing
import TestFixtures
import VocalCore
@testable import TapeUI

@MainActor
@Suite struct TapePrintTests {
    private let takeA = TakeID()

    @Test func printOnTheTapeComesFromRealFrames() throws {
        let vm = PillFixtures.model()
        let silence = SignalFrame.flat(0)
        vm.listen(silence, times: 30, take: takeA)
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).deck.print.isEmpty)

        let features = try Fixture.features()
        for i in 0..<60 {
            vm.apply(.listening(SignalFrame(level: features.level[i], bands: features.bands[i]), takeStartedAt: PillFixtures.start, take: takeA))
        }
        let before = vm.face(at: PillFixtures.start, reduceMotion: false).deck.print
        let cellsBefore = vm.motion.printCells.count
        let travelBefore = vm.motion.travel
        #expect(!before.isEmpty)
        #expect(before.map(\.level) == vm.motion.printCells.suffix(before.count).reversed().map(\.level))
        vm.listen(silence, times: 30, take: takeA)
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).deck.print == before)

        vm.listen(.flat(0.6), times: 12, take: takeA)
        let moved = vm.motion.travel - travelBefore
        let added = vm.motion.printCells.count - cellsBefore
        let after = vm.face(at: PillFixtures.start, reduceMotion: false).deck.print
        #expect(added > 0)
        for (k, mark) in before.enumerated() where k + added < after.count {
            #expect(abs(after[k + added].distance - mark.distance - moved) < 1e-9, "mark \(k)")
        }
        #expect(after.allSatisfy { $0.distance <= DeckGeometry.printReach })
    }

    @Test func printStartsAfreshOnEachSide() {
        let vm = PillFixtures.model()
        while vm.motion.side == .a { vm.apply(.listening(.flat(1), takeStartedAt: PillFixtures.start, take: takeA)) }
        let justReversed = vm.face(at: PillFixtures.start, reduceMotion: false).deck.print
        #expect(justReversed.count <= 1)
        vm.listen(.flat(1), times: 20, take: takeA)
        let deck = vm.face(at: PillFixtures.start, reduceMotion: false).deck
        #expect(!deck.takeUpOnRight)
        #expect(!deck.print.isEmpty)
        #expect(deck.print.allSatisfy { $0.distance <= vm.motion.sideTravel + TapeMotion.cellWidth })
    }

    @Test func printShowsUnderReduceMotionButNothingBlurs() throws {
        let vm = PillFixtures.model()
        vm.listen(.flat(0.7), times: 90, take: takeA)
        let still = vm.face(at: PillFixtures.start, reduceMotion: true).deck
        let moving = vm.face(at: PillFixtures.start, reduceMotion: false).deck
        #expect(!still.print.isEmpty)
        #expect(still.leftBlur == 0 && still.rightBlur == 0)
        #expect(abs(moving.rightBlur + vm.motion.takeSpin * TapeMotion.shutter) < 1e-12)
        #expect(abs(moving.leftBlur + vm.motion.supplySpin * TapeMotion.shutter) < 1e-12)
        #expect(abs(moving.rightBlur) > abs(moving.leftBlur))
        vm.apply(.reading(progress: nil, take: takeA))
        let cut = vm.face(at: PillFixtures.start, reduceMotion: false).deck
        #expect(cut.leftBlur == 0 && cut.rightBlur == 0 && cut.print == moving.print)
    }

    @Test func reduceMotionPrintStaysPut() {
        let vm = PillFixtures.model()
        let cellFrames = Int((TapeMotion.cellWidth / (0.7 * TapeMotion.speed * PillViewModel.frameInterval)).rounded(.up))
        vm.listen(.flat(0.7), times: 3 * cellFrames, take: takeA)
        let early = vm.face(at: PillFixtures.start, reduceMotion: true).deck.print
        vm.listen(.flat(0.7), times: 2 * cellFrames, take: takeA)
        let later = vm.face(at: PillFixtures.start, reduceMotion: true).deck.print
        #expect(later.count > early.count)
        let settled = early.dropFirst().map(\.distance)
        #expect(settled.allSatisfy { d in later.contains { $0.distance == d } })
        let straight = DeckGeometry.guideRight.x - DeckGeometry.headGap.x
        #expect(later.allSatisfy { $0.distance >= DeckGeometry.stillPrintStart && $0.distance <= straight })
        for _ in 0..<(DeckGeometry.stillPrintCells * cellFrames) {
            vm.apply(.listening(.flat(0.7), takeStartedAt: PillFixtures.start, take: takeA))
        }
        #expect(vm.face(at: PillFixtures.start, reduceMotion: true).deck.print.count <= DeckGeometry.stillPrintCells)
    }

    @Test func softAndLoudSyllablesPrintDifferentHeights() {
        #expect(Deck.tickHeight(0.4) < Deck.tickHeight(0.55))
        #expect(Deck.tickHeight(0.55) < Deck.tickHeight(0.75))
        let tapeWidth = 3.0
        #expect(Deck.tickHeight(0.75) <= tapeWidth)
        #expect(Deck.tickHeight(0) > 0)
    }

    @Test func longTakeCarriesOnlyTheVisiblePrint() {
        let vm = PillFixtures.model()
        vm.listen(.flat(0.5), times: 5 * 60 * 60, take: takeA)
        #expect(vm.motion.printCells.count > 3_000)
        let print = vm.face(at: PillFixtures.start, reduceMotion: false).deck.print
        #expect(print.count <= Int(DeckGeometry.printReach / TapeMotion.cellWidth) + 1)
        #expect(print.allSatisfy { $0.distance <= DeckGeometry.printReach })
    }
}
