import Foundation
import Testing
import VocalCore
@testable import TapeUI

@MainActor
@Suite struct PillNoticeTests {
    private let takeA = TakeID()

    @Test func noticeHangsUnderTheLiveDeck() {
        let vm = PillFixtures.model()
        vm.listen(.flat(0.7), times: 90, take: takeA)
        let live = vm.face(at: PillFixtures.start, reduceMotion: false).deck
        vm.apply(.notice(.switchedToBuiltInMic, frame: nil))
        let face = vm.face(at: PillFixtures.start, reduceMotion: false)
        #expect(face.deck == live)
        #expect(face.lower == .label(LabelLayout("Switched to MacBook mic")))
        vm.apply(.listening(.flat(0.7), takeStartedAt: PillFixtures.start, take: takeA))
        #expect(abs(vm.motion.travel - 91 * 0.7 * TapeMotion.speed * PillViewModel.frameInterval) < 1e-9)
    }

    @Test func framesUnderTheNoticeKeepTheDeckMoving() {
        let vm = PillFixtures.model()
        vm.listen(.flat(0.7), times: 90, take: takeA)
        vm.apply(.notice(.switchedToBuiltInMic, frame: nil))
        for _ in 0..<30 { vm.apply(.notice(.switchedToBuiltInMic, frame: .flat(0.4))) }
        #expect(abs(vm.motion.travel - (90 * 0.7 + 30 * 0.4) * TapeMotion.speed * PillViewModel.frameInterval) < 1e-9)
        let unbroken = PillFixtures.model()
        unbroken.listen(.flat(0.7), times: 90, take: takeA)
        unbroken.listen(.flat(0.4), times: 30, take: takeA)
        let face = vm.face(at: PillFixtures.start, reduceMotion: false)
        #expect(face.deck == unbroken.face(at: PillFixtures.start, reduceMotion: false).deck)
        #expect(face.lower == .label(LabelLayout("Switched to MacBook mic")))
    }

    @Test func noticeBeforeTheMicIsLiveKeepsTheStartingLook() {
        let vm = PillFixtures.model()
        vm.apply(.starting(take: takeA))
        let starting = vm.face(at: PillFixtures.start, reduceMotion: false).deck
        vm.apply(.notice(.switchedToBuiltInMic, frame: nil))
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).deck == starting)
    }
}
