import AppKit
import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

public enum Brand {
    public static let paper = Color(hex: 0xECEBE6)
    public static let ink = Color(hex: 0x141414)
    public static let shell = Color(hex: 0x2A2C2F)
    public static let oxide = Color(hex: 0x7A4A2E)

    static let hub = Color(hex: 0xD9D7D0)
}

public enum Signal {
    public static let read = Color(hex: 0x2F7CF6)
    public static let jam = Color(hex: 0xD81B7A)
}

public enum TapeType {
    public static func stamp(_ size: CGFloat) -> Font {
        .system(size: size, weight: .heavy).width(.expanded)
    }

    static func stampNSFont(_ size: CGFloat) -> NSFont {
        .systemFont(ofSize: size, weight: .heavy, width: .expanded)
    }

    public static func counter(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .monospaced)
    }

    public static func body(_ size: CGFloat) -> Font {
        .system(size: size)
    }
}

public enum Rule {
    public struct LeaderHatch: View {
        let height: CGFloat

        public init(height: CGFloat = 6) {
            self.height = height
        }

        public var body: some View {
            Canvas { context, size in
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Brand.ink))
                var hatch = Path()
                var x = -size.height
                while x < size.width {
                    hatch.move(to: CGPoint(x: x, y: size.height))
                    hatch.addLine(to: CGPoint(x: x + size.height, y: 0))
                    x += 5
                }
                context.stroke(hatch, with: .color(Brand.paper.opacity(0.85)), lineWidth: 1.4)
            }
            .frame(height: height)
        }
    }

    public struct SpliceRule: View {
        public init() {}

        public var body: some View {
            Canvas { context, size in
                let y = size.height / 2
                var dash = Path()
                dash.move(to: CGPoint(x: 0, y: y))
                dash.addLine(to: CGPoint(x: size.width, y: y))
                context.stroke(dash, with: .color(Brand.ink.opacity(0.55)), style: StrokeStyle(lineWidth: 0.75, dash: [3, 2.5]))
                var cut = Path()
                for x in [14, size.width - 22] {
                    cut.move(to: CGPoint(x: x, y: y + 4))
                    cut.addLine(to: CGPoint(x: x + 5, y: y - 4))
                    cut.move(to: CGPoint(x: x + 3, y: y + 4))
                    cut.addLine(to: CGPoint(x: x + 8, y: y - 4))
                }
                context.stroke(cut, with: .color(Brand.ink), lineWidth: 1.1)
            }
            .frame(height: 10)
        }
    }

    public struct FoldLine: View {
        public init() {}

        public var body: some View {
            Rectangle().fill(Brand.ink).frame(height: 1.5)
        }
    }
}
