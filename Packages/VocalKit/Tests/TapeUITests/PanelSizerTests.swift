import CoreGraphics
import Testing
import TapeUI

@MainActor
struct PanelSizerTests {
    private let idle = CGSize(width: 67, height: 26)
    private let deck = CGSize(width: 156, height: 50)
    private let labelled = CGSize(width: 156, height: 75)

    @Test func growingResizesAtOnce() {
        #expect(PanelSizer.step(current: idle, pending: nil, target: labelled) == .resizeNow(labelled))
        #expect(PanelSizer.step(current: deck, pending: nil, target: labelled) == .resizeNow(labelled))
    }

    @Test func shrinkingWaits() {
        #expect(PanelSizer.step(current: labelled, pending: nil, target: idle) == .scheduleShrink(idle))
    }

    @Test func runOfSameSizeFramesKeepsOneShrinkPending() {
        var pending: CGSize?
        var steps: [PanelSizer.Step] = []
        for _ in 0..<60 {
            let step = PanelSizer.step(current: labelled, pending: pending, target: deck)
            steps.append(step)
            if case .scheduleShrink(let size) = step { pending = size }
        }
        #expect(steps.first == .scheduleShrink(deck))
        #expect(steps.dropFirst().allSatisfy { $0 == .keepPending })
    }

    @Test func growingDuringAPendingShrinkResizesAtOnce() {
        #expect(PanelSizer.step(current: deck, pending: idle, target: labelled) == .resizeNow(labelled))
    }

    @Test func returningToTheCurrentSizeCancelsThePendingShrink() {
        #expect(PanelSizer.step(current: labelled, pending: idle, target: labelled) == .cancelPending)
        #expect(PanelSizer.step(current: deck, pending: nil, target: deck) == .cancelPending)
    }

    @Test func aDifferentSmallerTargetRestartsTheShrink() {
        #expect(PanelSizer.step(current: labelled, pending: deck, target: idle) == .scheduleShrink(idle))
    }
}
