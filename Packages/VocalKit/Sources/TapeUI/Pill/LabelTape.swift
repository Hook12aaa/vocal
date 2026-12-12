import SwiftUI

struct LabelTape: View {
    nonisolated static let tracking = 0.02
    nonisolated static let oneLineTextWidth = 104.0
    nonisolated static let twoLineTextWidth = 128.0
    static let leading = 1.22
    private static let tuck = DeckGeometry.body.minY
    private static let oneLineRise = 17.0
    private static let twoLineRise = 27.0
    private static let offCentreCut = 1.0
    private static let centreX = DeckGeometry.body.midX + offCentreCut

    let layout: LabelLayout

    var body: some View {
        Canvas { context, _ in
            context.translateBy(x: -PillFrame.labelled.minX, y: -PillFrame.labelled.minY)
            Deck.layer(&context, layout.lines.count == 1 ? .labelTape : .labelTapeTwoLine)
            let size = Self.fontSize(lines: layout.lines.count)
            let lead = size * Self.leading
            let centre = Self.textCentre(lines: layout.lines.count)
            let first = centre.y - lead * Double(layout.lines.count - 1) / 2
            for (k, line) in layout.lines.enumerated() {
                context.draw(Self.stamp(line, size: size), at: CGPoint(x: centre.x, y: first + lead * Double(k)), anchor: .center)
            }
        }
        .frame(width: PillFrame.labelled.width, height: PillFrame.labelled.height)
    }

    nonisolated static func fontSize(lines: Int) -> Double {
        lines == 1 ? 9 : 8
    }

    nonisolated static func textWidth(lines: Int) -> Double {
        lines == 1 ? oneLineTextWidth : twoLineTextWidth
    }

    static func outerEdge(lines: Int) -> Double {
        tuck - (lines == 1 ? oneLineRise : twoLineRise)
    }

    static func textCentre(lines: Int) -> CGPoint {
        CGPoint(x: centreX, y: (tuck + outerEdge(lines: lines)) / 2)
    }

    static func stamp(_ line: String, size: Double) -> Text {
        Text(line)
            .font(TapeType.stamp(size))
            .tracking(size * tracking)
            .foregroundStyle(Brand.ink)
    }
}
