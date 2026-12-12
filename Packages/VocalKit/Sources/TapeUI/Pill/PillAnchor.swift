import CoreGraphics

@MainActor
public enum PillAnchor {
    public static let deckMargin = 12.0

    public static func `default`(in visibleFrame: CGRect) -> CGPoint {
        CGPoint(x: visibleFrame.midX, y: visibleFrame.minY + deckMargin - PillView.deckBottomInset)
    }

    public static func clamped(_ anchor: CGPoint, in visibleFrame: CGRect) -> CGPoint {
        let tallest = PillView.largestSize
        let x = min(max(anchor.x, visibleFrame.minX + tallest.width / 2), visibleFrame.maxX - tallest.width / 2)
        let y = min(max(anchor.y, visibleFrame.minY - PillView.deckBottomInset), visibleFrame.maxY - tallest.height)
        return CGPoint(x: x, y: y)
    }
}
