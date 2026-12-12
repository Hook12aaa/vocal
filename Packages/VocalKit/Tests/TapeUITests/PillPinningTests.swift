import AppKit
import SwiftUI
import Testing
import VocalCore
@testable import TapeUI

@MainActor
struct PillPinningTests {
    private func opaqueBounds<V: View>(_ view: V) throws -> (fromBottom: Int, centreOffset: Double) {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        let image = try #require(renderer.cgImage)
        let bitmap = NSBitmapImageRep(cgImage: image)
        var minX = image.width, maxX = -1, maxRow = -1
        for row in 0..<image.height {
            for x in 0..<image.width {
                let pixel = try #require(bitmap.colorAt(x: x, y: row))
                guard pixel.alphaComponent > 0.5 else { continue }
                minX = min(minX, x); maxX = max(maxX, x); maxRow = max(maxRow, row)
            }
        }
        try #require(maxX >= 0, "nothing opaque was drawn")
        return (image.height - 1 - maxRow, Double(minX + maxX + 1) / 2 - Double(image.width) / 2)
    }

    @Test func idlePillStaysOnTheBottomEdgeOfALargerWindow() throws {
        let vm = PillViewModel(clock: FixedClock(date: .now), sleep: parkedSleep, labelHold: PillFixtures.labelHold)
        let alone = try opaqueBounds(PillView(model: vm, frozenAt: .now, reduceMotion: false))
        let large = PillView.largestSize
        let pinned = try opaqueBounds(
            PillView(model: vm, frozenAt: .now, reduceMotion: false).pinnedToWindowBottom().frame(width: large.width, height: large.height))
        #expect(pinned.fromBottom == alone.fromBottom)
        #expect(abs(pinned.centreOffset - alone.centreOffset) <= 0.5, "pinned \(pinned), alone \(alone)")
    }
}
