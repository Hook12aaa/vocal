import SwiftUI

private struct IconGrid {
    let origin: CGPoint
    let unit: Double

    init(_ rect: CGRect) {
        let side = min(rect.width, rect.height)
        unit = side / 16
        origin = CGPoint(x: rect.midX - side / 2, y: rect.midY - side / 2)
    }

    func point(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: origin.x + x * unit, y: origin.y + y * unit)
    }

    func rect(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> CGRect {
        CGRect(origin: point(x, y), size: CGSize(width: width * unit, height: height * unit))
    }

    func disc(_ x: Double, _ y: Double, radius: Double) -> CGPath {
        let center = point(x, y), r = radius * unit
        return CGPath(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r), transform: nil)
    }

    func ring(_ x: Double, _ y: Double, radius: Double, width: Double) -> CGPath {
        disc(x, y, radius: radius).copy(strokingWithWidth: width * unit, lineCap: .butt, lineJoin: .miter, miterLimit: 4)
    }
}

public struct ReelIcon: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let grid = IconGrid(rect)
        var body = grid.disc(8, 8, radius: 5.6)
        for k in 0..<3 {
            let angle = -Double.pi / 2 + Double(k) * 2 * .pi / 3
            body = body.subtracting(grid.disc(8 + cos(angle) * 1.5, 8 + sin(angle) * 1.5, radius: 0.7))
        }
        body = body.subtracting(grid.ring(8, 8, radius: 3.4, width: 0.7))
        return Path(grid.ring(8, 8, radius: 7.2, width: 1.2).union(body))
    }
}

public struct TapeHeadIcon: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let grid = IconGrid(rect)
        let tape = CGPath(rect: grid.rect(0.5, 2.8, 15, 2.4), transform: nil)
        let head = CGPath(roundedRect: grid.rect(3.5, 6.5, 9, 8), cornerWidth: 1.6 * grid.unit, cornerHeight: 1.6 * grid.unit, transform: nil)
        let gap = CGPath(rect: grid.rect(7.5, 6.5, 1, 4), transform: nil)
        return Path(tape.union(head.subtracting(gap)))
    }
}

public struct CueMarkIcon: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let grid = IconGrid(rect)
        var path = Path(CGPath(rect: grid.rect(0.5, 10.2, 15, 3.4), transform: nil))
        path.move(to: grid.point(4, 1.5))
        path.addLine(to: grid.point(12, 1.5))
        path.addLine(to: grid.point(8, 7))
        path.closeSubpath()
        path.addRect(grid.rect(7.4, 6.5, 1.2, 3.1))
        return path
    }
}

public struct ClipboardIcon: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let grid = IconGrid(rect)
        let board = CGPath(roundedRect: grid.rect(2.6, 2.6, 10.8, 12.8), cornerWidth: 1.4 * grid.unit, cornerHeight: 1.4 * grid.unit,
                           transform: nil)
            .copy(strokingWithWidth: 1.2 * grid.unit, lineCap: .butt, lineJoin: .miter, miterLimit: 4)
        let clip = CGPath(roundedRect: grid.rect(5, 0.8, 6, 3.4), cornerWidth: 0.8 * grid.unit, cornerHeight: 0.8 * grid.unit,
                          transform: nil)
        var path = Path(board.union(clip))
        path.addRect(grid.rect(5, 7.4, 6, 1.2))
        path.addRect(grid.rect(5, 10.6, 4, 1.2))
        return path
    }
}

public struct RecStopIcon: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let grid = IconGrid(rect)
        var path = Path(grid.disc(4.5, 8, radius: 3.5))
        path.addRect(grid.rect(9.5, 4.5, 6, 7))
        return path
    }
}

public struct CassetteGlyph: Shape {
    public static let accessibilityLabel = "Vocal"
    static let grid = 18.0
    static let weight = 1.7

    public init() {}

    public func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let s = side / Self.grid
        let origin = CGPoint(x: rect.midX - side / 2, y: rect.midY - side / 2)
        func point(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: origin.x + x * s, y: origin.y + y * s) }
        var line = Path()
        line.addRoundedRect(in: CGRect(origin: point(1.25, 3.5), size: CGSize(width: 15.5 * s, height: 11.5 * s)),
                            cornerSize: CGSize(width: 2.2 * s, height: 2.2 * s))
        line.addEllipse(in: CGRect(origin: point(4.3, 6.3), size: CGSize(width: 3.6 * s, height: 3.6 * s)))
        line.addEllipse(in: CGRect(origin: point(10.1, 6.3), size: CGSize(width: 3.6 * s, height: 3.6 * s)))
        line.move(to: point(5.2, 15))
        line.addLine(to: point(6.4, 12.2))
        line.addLine(to: point(11.6, 12.2))
        line.addLine(to: point(12.8, 15))
        return line.strokedPath(StrokeStyle(lineWidth: Self.weight * s, lineCap: .round, lineJoin: .round))
    }
}
