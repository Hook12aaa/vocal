import AppKit
import CoreText

struct LabelLayout: Equatable {
    let lines: [String]

    init(_ copy: String) {
        let fitting = LabelLines(copy).layouts.first { layout in
            layout.allSatisfy { Self.width(of: $0, lines: layout.count) <= LabelTape.textWidth(lines: layout.count) }
        }
        guard let fitting else { preconditionFailure("\"\(copy)\" fits neither label tape") }
        lines = fitting
    }

    static func width(of line: String, lines: Int) -> Double {
        let size = LabelTape.fontSize(lines: lines)
        let font = TapeType.stampNSFont(size)
        let attributed = NSAttributedString(string: line, attributes: [.font: font, .kern: size * LabelTape.tracking])
        return CTLineGetTypographicBounds(CTLineCreateWithAttributedString(attributed), nil, nil, nil)
    }
}
