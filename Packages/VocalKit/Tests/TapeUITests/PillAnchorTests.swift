import CoreGraphics
import Testing
import TapeUI

@MainActor
struct PillAnchorTests {
    private static let macBookScreen = CGSize(width: 1728, height: 1117)
    private static let dockHeight = 75.0
    private static let menuBarHeight = 34.0
    private let visible = CGRect(x: 0, y: Self.dockHeight, width: Self.macBookScreen.width,
                                 height: Self.macBookScreen.height - Self.dockHeight - Self.menuBarHeight)
    private var tallest: CGSize { PillView.largestSize }
    private var inset: Double { PillView.deckBottomInset }

    @Test func defaultSitsTheDeckTwelvePointsAboveTheVisibleBottom() {
        let anchor = PillAnchor.default(in: visible)
        #expect(anchor == CGPoint(x: 864, y: 75 + 12 - inset))
    }

    @Test func aSpotWhereEverythingFitsIsKept() {
        let spot = CGPoint(x: 400, y: 500)
        #expect(PillAnchor.clamped(spot, in: visible) == spot)
    }

    @Test func nearTheTopIsMovedDownSoTheTallestPillFits() {
        let clamped = PillAnchor.clamped(CGPoint(x: 864, y: 1070), in: visible)
        #expect(clamped == CGPoint(x: 864, y: visible.maxY - tallest.height))
    }

    @Test func underTheDockIsMovedUpSoTheDeckClearsIt() {
        let clamped = PillAnchor.clamped(CGPoint(x: 864, y: 20), in: visible)
        #expect(clamped == CGPoint(x: 864, y: visible.minY - inset))
    }

    @Test func offEitherSideIsMovedInside() {
        #expect(PillAnchor.clamped(CGPoint(x: 10, y: 500), in: visible) == CGPoint(x: tallest.width / 2, y: 500))
        #expect(PillAnchor.clamped(CGPoint(x: 1800, y: 500), in: visible) == CGPoint(x: 1728 - tallest.width / 2, y: 500))
    }

    @Test func theDefaultNeedsNoClamping() {
        let anchor = PillAnchor.default(in: visible)
        #expect(PillAnchor.clamped(anchor, in: visible) == anchor)
    }
}
