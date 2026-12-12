import Foundation
import Testing
import VocalCore
@testable import TapeUI

@MainActor
@Suite struct PillCopyTests {
    @Test func messagesAreTheSpecCopy() {
        let expected: [(JamReason, String)] = [
            (.micAccessOff, "Vocal can't hear you — tap to fix"),
            (.typingAccessOff, "Copied — tap to let Vocal type"),
            (.modelMissing, "Setting up — tap to finish"),
            (.micUnavailable, "No microphone — tap to choose one"),
            (.micDisconnected, "Mic unplugged — tap to try again"),
            (.transcriptionFailed, "Couldn't hear that — tap to try again"),
            (.storageFailed, "Couldn't save — tap for help"),
        ]
        for (reason, copy) in expected { #expect(PillCopy.message(for: reason) == copy) }
        #expect(PillCopy.message(for: .switchedToBuiltInMic) == "Switched to MacBook mic")
        #expect(PillCopy.landedMessage(words: 24, typed: true) == "24 words typed")
        #expect(PillCopy.landedMessage(words: 1, typed: true) == "1 word typed")
        #expect(PillCopy.landedMessage(words: 24, typed: false) == "Copied — press ⌘V to paste")
        #expect(PillCopy.nothingHeardMessage == "Didn't catch anything")
        #expect(SetupCopy.gettingReady(0.4) == "Getting ready… 40%")
        #expect(SetupCopy.gettingReady(0.999) == "Getting ready… 99%")
    }

    private func label(_ vm: PillViewModel) -> String? {
        guard case .label(let layout) = vm.face(at: PillFixtures.start, reduceMotion: false).lower else { return nil }
        return layout.lines.joined(separator: " ")
    }

    @Test func faceLabelsUseTheMessages() {
        let vm = PillFixtures.model()
        vm.apply(.jam(.micDisconnected))
        #expect(label(vm) == "Mic unplugged — tap to try again")
        vm.apply(.landed(words: 1, typed: true))
        #expect(label(vm) == "1 word typed")
        vm.apply(.nothingHeard)
        #expect(label(vm) == "Didn't catch anything")
    }

    @Test func modelMissingShowsDownloadProgressWhileItRuns() {
        let vm = PillFixtures.model()
        vm.apply(.jam(.modelMissing))
        #expect(label(vm) == "Setting up — tap to finish")
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).deck.head == .error)
        vm.setupProgress = 0.4
        #expect(label(vm) == "Getting ready… 40%")
        let deck = vm.face(at: PillFixtures.start, reduceMotion: false).deck
        #expect(deck.head == .read && deck.tape == .threaded)
        vm.apply(.jam(.micAccessOff))
        #expect(label(vm) == "Vocal can't hear you — tap to fix")
    }
}
