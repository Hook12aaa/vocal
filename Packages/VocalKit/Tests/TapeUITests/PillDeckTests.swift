import Foundation
import Testing
import VocalCore
@testable import TapeUI

@MainActor
@Suite struct PillDeckTests {
    private let takeA = TakeID()
    private let takeB = TakeID()

    @Test func startingIsAFreshStillDeckWithTheLampOff() {
        let vm = PillFixtures.model()
        vm.listen(.flat(0.9), times: 120, take: takeA)
        vm.apply(.reading(progress: nil, take: takeA))
        vm.apply(.starting(take: takeB))
        let deck = vm.face(at: PillFixtures.start, reduceMotion: false).deck
        #expect(vm.motion.travel == 0)
        #expect(deck.head == .off)
        #expect(deck.lamp == 0)
        #expect(deck.leftRadius == TapeMotion.fullRadius && deck.rightRadius == TapeMotion.hubRadius)
        #expect(deck.leftTurn == 0 && deck.rightTurn == 0)
        #expect(deck.tape == .threaded)
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).lower == .none)
    }

    @Test func listeningAfterStartingKeepsTheFreshMotion() {
        let vm = PillFixtures.model()
        vm.apply(.starting(take: takeA))
        vm.apply(.listening(.flat(1), takeStartedAt: PillFixtures.start, take: takeA))
        vm.apply(.listening(.flat(1), takeStartedAt: PillFixtures.start, take: takeA))
        #expect(abs(vm.motion.travel - 2 * TapeMotion.speed * PillViewModel.frameInterval) < 1e-9)
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).deck.head == .rec)
    }

    @Test func listeningLampFollowsTheVoice() {
        let vm = PillFixtures.model()
        vm.apply(.listening(.flat(0.3), takeStartedAt: PillFixtures.start, take: takeA))
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).deck.lamp == 0.3)
        vm.apply(.listening(.flat(0.85), takeStartedAt: PillFixtures.start, take: takeA))
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).deck.lamp == 0.85)
        vm.apply(.listening(.flat(0), takeStartedAt: PillFixtures.start, take: takeA))
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).deck.lamp == 0)
    }

    @Test func problemsSlackTheTapeAndLightTheHeadMagenta() {
        let vm = PillFixtures.model()
        for reason in PillCopy.reasons {
            vm.apply(.jam(reason))
            let deck = vm.face(at: PillFixtures.start, reduceMotion: false).deck
            #expect(deck.head == .error && deck.tape == .slack && deck.lamp == 0, "\(reason)")
        }
    }

    @Test func eachStateLightsItsHead() throws {
        let vm = PillFixtures.model()
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).deck.head == .off)
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).isIdle)
        vm.apply(.listening(.flat(0.5), takeStartedAt: PillFixtures.start, take: takeA))
        vm.apply(.reading(progress: nil, take: takeA))
        let reading = vm.face(at: PillFixtures.start, reduceMotion: false).deck
        #expect(reading.head == .read && reading.lamp == 0)
        vm.apply(.landed(words: 2, typed: true))
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).deck.head == .off)
    }

    @Test func deckIdentityChangesOnlyWhenTheReelsSwap() {
        let vm = PillFixtures.model()
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).reversals == 0)
        while vm.motion.side == .a { vm.apply(.listening(.flat(1), takeStartedAt: PillFixtures.start, take: takeA)) }
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).reversals == 1)
        vm.apply(.reading(progress: nil, take: takeA))
        vm.apply(.landed(words: 30, typed: true))
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).reversals == 1)
        vm.apply(.idle)
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).isIdle)
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).reversals == 1)
        vm.apply(.jam(.micAccessOff))
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).reversals == 1)
        vm.apply(.starting(take: takeB))
        vm.apply(.listening(.flat(0.5), takeStartedAt: PillFixtures.start, take: takeB))
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).reversals == 1)
    }

    @Test func reversingKeepsThePacksWhereTheyAre() {
        let vm = PillFixtures.model()
        var before = vm.face(at: PillFixtures.start, reduceMotion: false).deck
        while vm.motion.side == .a {
            before = vm.face(at: PillFixtures.start, reduceMotion: false).deck
            vm.apply(.listening(.flat(1), takeStartedAt: PillFixtures.start, take: takeA))
        }
        let after = vm.face(at: PillFixtures.start, reduceMotion: false).deck
        #expect(abs(after.leftRadius - before.leftRadius) < 0.3)
        #expect(abs(after.rightRadius - before.rightRadius) < 0.3)
        #expect(after.leftRadius == TapeMotion.hubRadius && after.rightRadius == TapeMotion.fullRadius)
    }

    @Test func reduceMotionHoldsReelsButTheLampStillFollowsTheVoice() {
        let vm = PillFixtures.model()
        vm.listen(.flat(0.8), times: 90, take: takeA)
        let still = vm.face(at: PillFixtures.start, reduceMotion: true).deck
        let moving = vm.face(at: PillFixtures.start, reduceMotion: false).deck
        #expect(still.leftTurn == 0 && still.rightTurn == 0)
        #expect(moving.rightTurn != 0)
        #expect(still.lamp == 0.8 && still.lamp == moving.lamp)
        #expect(still.rightRadius == moving.rightRadius)
    }

    @Test func newTakeResetsMotion() {
        let vm = PillFixtures.model()
        vm.listen(.flat(1), times: 60, take: takeA)
        vm.apply(.reading(progress: nil, take: takeA))
        vm.apply(.listening(.flat(1), takeStartedAt: PillFixtures.start.addingTimeInterval(5), take: takeB))
        #expect(abs(vm.motion.travel - TapeMotion.speed * PillViewModel.frameInterval) < 1e-9)
    }
}
