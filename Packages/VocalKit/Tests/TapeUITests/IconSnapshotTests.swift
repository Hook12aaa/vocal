import SnapshotTesting
import SwiftUI
import Testing
@testable import TapeUI

@MainActor
@Suite struct IconSnapshotTests {
    private struct IconRow: View {
        let size: CGFloat

        var body: some View {
            HStack(spacing: size * 0.75) {
                ReelIcon().fill(Brand.ink).frame(width: size, height: size)
                TapeHeadIcon().fill(Brand.ink).frame(width: size, height: size)
                CueMarkIcon().fill(Brand.ink).frame(width: size, height: size)
                RecStopIcon().fill(Brand.ink).frame(width: size, height: size)
                CassetteGlyph().fill(Brand.ink).frame(width: size, height: size)
            }
        }
    }

    @Test func allIcons() {
        let sheet = VStack(alignment: .leading, spacing: 12) {
            IconRow(size: 16)
            IconRow(size: 48)
            Rule.LeaderHatch()
            Rule.SpliceRule()
            Rule.FoldLine()
        }
        .padding(16)
        .frame(width: 520)
        .background(Brand.paper)
        assertSnapshot(of: hosted(sheet), as: snapshotImage)
    }

    @Test func menuBarGlyph() {
        func bar(_ ink: Color, _ ground: Color) -> some View {
            HStack(spacing: 14) {
                CassetteGlyph().fill(ink).frame(width: 18, height: 18)
                Image(systemName: "wifi").font(.system(size: 13, weight: .medium)).foregroundStyle(ink)
            }
            .padding(.horizontal, 10)
            .frame(height: 24)
            .background(ground)
        }
        let sheet = HStack(alignment: .center, spacing: 16) {
            CassetteGlyph().fill(Brand.ink).frame(width: 108, height: 108)
                .background(Rectangle().stroke(Brand.ink.opacity(0.15), lineWidth: 0.5))
            VStack(spacing: 8) {
                bar(.black, Color(hex: 0xEDE9E2))
                bar(.white, Color(hex: 0x2A2723))
            }
        }
        .padding(16)
        .background(Brand.paper)
        assertSnapshot(of: hosted(sheet), as: snapshotImage)
    }
}
