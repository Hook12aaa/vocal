import CoreGraphics

public enum PanelSizer {
    public enum Step: Equatable, Sendable {
        case resizeNow(CGSize)
        case scheduleShrink(CGSize)
        case keepPending
        case cancelPending
    }

    public static func step(current: CGSize, pending: CGSize?, target: CGSize) -> Step {
        if target == pending { return .keepPending }
        if target == current { return .cancelPending }
        guard target.width <= current.width, target.height <= current.height else { return .resizeNow(target) }
        return .scheduleShrink(target)
    }
}
