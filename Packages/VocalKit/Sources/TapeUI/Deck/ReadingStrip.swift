import SwiftUI

struct ReadingStrip: View {
    static let maxLength = LabelTape.oneLineTextWidth
    static let bandHeight = 9.0
    static let binGap = 0.3
    static let pointerHeight = 4.5

    let strip: TakeStrip
    let head: ReadHead

    var body: some View {
        Canvas { context, _ in
            context.translateBy(x: -PillFrame.labelled.minX, y: -PillFrame.labelled.minY)
            draw(&context)
        }
        .frame(width: PillFrame.labelled.width, height: PillFrame.labelled.height)
    }

    private func draw(_ c: inout GraphicsContext) {
        Deck.layer(&c, .labelTape)
        let centre = LabelTape.textCentre(lines: 1)
        let band = CGRect(x: centre.x - strip.length / 2, y: centre.y - Self.bandHeight / 2, width: strip.length, height: Self.bandHeight)
        let binLength = strip.bins.isEmpty ? 0 : strip.length / Double(strip.bins.count)
        for (index, tracks) in strip.bins.enumerated() {
            guard let tracks else { continue }
            let strength = min(1, tracks.reduce(0, +) / Double(tracks.count) * 1.6)
            if strength < 0.03 { continue }
            let isRead: Bool = switch head {
            case .determinate(let progress): (Double(index) + 0.5) / Double(strip.bins.count) < progress
            case .sweep: false
            }
            let height = band.height * strength
            c.fill(Path(CGRect(x: band.minX + Double(index) * binLength + Self.binGap, y: band.midY - height / 2,
                               width: binLength - 2 * Self.binGap, height: height)),
                   with: .color(isRead ? Signal.read : Brand.ink.opacity(0.78)))
        }
        let tapeTop = LabelTape.outerEdge(lines: 1)
        let x = band.minX + head.position * strip.length
        var marker = Path()
        marker.move(to: CGPoint(x: x, y: tapeTop))
        marker.addLine(to: CGPoint(x: x, y: band.maxY + 2))
        c.stroke(marker, with: .color(Signal.read), lineWidth: 1.2)
        var pointer = Path()
        pointer.move(to: CGPoint(x: x - 3, y: tapeTop - Self.pointerHeight))
        pointer.addLine(to: CGPoint(x: x + 3, y: tapeTop - Self.pointerHeight))
        pointer.addLine(to: CGPoint(x: x, y: tapeTop))
        pointer.closeSubpath()
        c.fill(pointer, with: .color(Signal.read))
    }
}
