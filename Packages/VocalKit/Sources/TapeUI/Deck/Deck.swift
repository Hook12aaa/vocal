import SwiftUI

struct DeckCanvas: View {
    let look: DeckLook

    var body: some View {
        Canvas { context, _ in
            context.translateBy(x: -DeckGeometry.frame.minX, y: -DeckGeometry.frame.minY)
            Deck.draw(&context, look)
        }
        .frame(width: DeckGeometry.frame.width, height: DeckGeometry.frame.height)
    }
}

enum Deck {
    static func draw(_ c: inout GraphicsContext, _ look: DeckLook) {
        layer(&c, .interior)
        pack(&c, radius: look.leftRadius, shift: 0)
        pack(&c, radius: look.rightRadius, shift: DeckGeometry.reelSpacing)
        winding(&c, centre: DeckGeometry.reelLeft, radius: look.leftRadius, turn: look.leftTurn, blur: look.leftBlur)
        winding(&c, centre: DeckGeometry.reelRight, radius: look.rightRadius, turn: look.rightTurn, blur: look.rightBlur)
        hub(&c, turn: look.leftTurn, blur: look.leftBlur, shift: 0)
        hub(&c, turn: look.rightTurn, blur: look.rightBlur, shift: DeckGeometry.reelSpacing)
        layer(&c, .spindle)
        let span = DeckLayers[.tapeSpan]
        let leftTangent = lowerTangent(from: DeckGeometry.guideLeft, centre: DeckGeometry.reelLeft, radius: look.leftRadius)
        let rightTangent = lowerTangent(from: DeckGeometry.guideRight, centre: DeckGeometry.reelRight, radius: look.rightRadius)
        ribbon(&c, span, from: leftTangent, to: DeckGeometry.guideLeft)
        ribbon(&c, span, from: DeckGeometry.guideRight, to: rightTangent)
        layer(&c, look.tape == .slack ? .tapeSlack : .tapePath)
        if look.tape == .threaded {
            printMarks(&c, look.print, guide: look.takeUpOnRight ? DeckGeometry.guideRight : DeckGeometry.guideLeft,
                       pack: look.takeUpOnRight ? rightTangent : leftTangent)
        }
        layer(&c, look.head.layer)
        layer(&c, .windowShade)
        layer(&c, .window)
        layer(&c, .shell)
        queueMarks(&c, count: look.queued)
        layer(&c, .lampOff)
        if look.lamp > 0 { layer(&c, .lampGlow, opacity: look.lamp) }
    }

    static func layer(_ c: inout GraphicsContext, _ name: DeckLayerName, opacity: Double = 1) {
        let layer = DeckLayers[name]
        var g = c
        g.opacity = opacity
        g.draw(layer.drawable, in: layer.rect)
    }

    private static func pack(_ c: inout GraphicsContext, radius: Double, shift: Double) {
        let centre = DeckGeometry.reelLeft
        let scale = radius / TapeMotion.fullRadius
        var g = c
        g.translateBy(x: centre.x + shift, y: centre.y)
        g.scaleBy(x: scale, y: scale)
        g.translateBy(x: -centre.x, y: -centre.y)
        let layer = DeckLayers[.tapePack]
        g.draw(layer.drawable, in: layer.rect)
    }

    private static func hub(_ c: inout GraphicsContext, turn: Double, blur: Double, shift: Double) {
        let centre = DeckGeometry.reelLeft
        let layer = DeckLayers[.reelHub]
        let sweep = max(-maxBlur, min(maxBlur, blur))
        let copies = sweep == 0 ? 1 : min(maxBlurCopies, Int((abs(sweep) / blurStep).rounded(.up)) + 1)
        func draw(_ g: inout GraphicsContext, _ angle: Double) {
            g.translateBy(x: centre.x + shift, y: centre.y)
            g.rotate(by: .radians(angle))
            g.translateBy(x: -centre.x, y: -centre.y)
            g.draw(layer.drawable, in: layer.rect)
        }
        guard copies > 1 else {
            var g = c
            draw(&g, turn)
            return
        }
        c.drawLayer { exposure in
            for k in 0..<copies {
                var g = exposure
                g.blendMode = .plusLighter
                g.opacity = 1 / Double(copies)
                draw(&g, turn - sweep * Double(k) / Double(copies - 1))
            }
        }
    }

    private static let maxBlurCopies = 10
    private static let blurStep = Double.pi / 36
    private static let hubSpokes = 3.0
    private static let maxBlur = 2 * Double.pi / hubSpokes

    private static func winding(_ c: inout GraphicsContext, centre: CGPoint, radius: Double, turn: Double, blur: Double) {
        var arcs = Path()
        var r = TapeMotion.hubRadius + 1.1
        var k = 0.0
        while r < radius - 0.45 {
            let start = turn + k * goldenAngle
            let trail = max(-Double.pi, min(Double.pi, blur))
            arcs.addArc(center: centre, radius: r, startAngle: .radians(min(start, start - trail)),
                        endAngle: .radians(max(start, start - trail) + 0.55), clockwise: false)
            r += 1.25
            k += 1
        }
        c.stroke(arcs, with: .color(Self.windingInk), style: StrokeStyle(lineWidth: 0.35, lineCap: .round))
    }

    private static let goldenAngle = 2.39996
    private static let windingInk = Color(hex: 0xF0D2B0, opacity: 0.26)

    private static let printLow = (r: 0.96, g: 0.89, b: 0.78)
    private static let printHigh = (r: 0.80, g: 0.89, b: 0.96)
    private static let printTick = TapeMotion.cellWidth / 2
    private static let quietSpeechLevel = 0.35
    private static let loudSpeechLevel = 0.8
    private static let shortestTick = 0.5
    private static let tallestTick = 2.8

    static func tickHeight(_ level: Double) -> Double {
        let loudness = min(1, max(0, (level - quietSpeechLevel) / (loudSpeechLevel - quietSpeechLevel)))
        return shortestTick + (tallestTick - shortestTick) * loudness
    }

    private static func printMarks(_ c: inout GraphicsContext, _ marks: [PrintMark], guide: CGPoint, pack: CGPoint) {
        guard !marks.isEmpty else { return }
        let gap = DeckGeometry.headGap
        let straight = abs(guide.x - gap.x)
        let along = guide.x > gap.x ? 1.0 : -1.0
        let slant = hypot(pack.x - guide.x, pack.y - guide.y)
        let slantAngle = atan2(pack.y - guide.y, pack.x - guide.x)
        for mark in marks where mark.distance <= straight + slant {
            var g = c
            if mark.distance <= straight {
                g.translateBy(x: gap.x + along * mark.distance, y: gap.y)
            } else {
                g.translateBy(x: guide.x, y: guide.y)
                g.rotate(by: .radians(slantAngle))
                g.translateBy(x: mark.distance - straight, y: 0)
            }
            let height = tickHeight(mark.level)
            let tone = mark.tone
            let ink = Color(.sRGB, red: printLow.r + (printHigh.r - printLow.r) * tone,
                            green: printLow.g + (printHigh.g - printLow.g) * tone,
                            blue: printLow.b + (printHigh.b - printLow.b) * tone, opacity: 0.92)
            g.fill(Path(CGRect(x: -printTick / 2, y: -height / 2, width: printTick, height: height)), with: .color(ink))
        }
    }

    private static func ribbon(_ c: inout GraphicsContext, _ span: DeckLayer, from a: CGPoint, to b: CGPoint) {
        let length = hypot(b.x - a.x, b.y - a.y)
        var g = c
        g.translateBy(x: a.x, y: a.y)
        g.rotate(by: .radians(atan2(b.y - a.y, b.x - a.x)))
        g.draw(span.drawable.resizable(),
               in: CGRect(x: -0.3, y: -span.rect.height / 2, width: length + 0.6, height: span.rect.height))
    }

    private static func queueMarks(_ c: inout GraphicsContext, count: Int) {
        guard count > 0 else { return }
        var marks = Path()
        for k in 0..<count {
            let mark = DeckGeometry.queueMark.offsetBy(dx: -Double(k) * DeckGeometry.queueMarkPitch, dy: 0)
            marks.addRoundedRect(in: mark, cornerSize: CGSize(width: 0.5, height: 0.5))
        }
        c.fill(marks, with: .color(Brand.ink.opacity(0.62)))
    }

    private static func lowerTangent(from point: CGPoint, centre: CGPoint, radius: Double) -> CGPoint {
        let dx = point.x - centre.x, dy = point.y - centre.y
        let distance = (dx * dx + dy * dy).squareRoot()
        let phi = atan2(dy, dx), alpha = acos(min(1, radius / distance))
        let lower = sin(phi + alpha) > sin(phi - alpha) ? phi + alpha : phi - alpha
        return CGPoint(x: centre.x + cos(lower) * radius, y: centre.y + sin(lower) * radius)
    }
}
