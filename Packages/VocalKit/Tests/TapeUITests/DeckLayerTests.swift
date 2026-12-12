import CoreGraphics
import Testing
@testable import TapeUI

@Suite struct DeckLayerTests {
    @Test func everyLayerLoadsFromTheBundle() throws {
        let layers = try DeckLayers.load()
        #expect(Set(layers.keys) == Set(DeckLayerName.allCases))
        let canvas = CGRect(origin: .zero, size: DeckGeometry.canvas)
        for (name, layer) in layers {
            #expect(layer.image.width > 0 && layer.image.height > 0, "\(name)")
            #expect(Double(layer.image.width) == layer.rect.width * DeckGeometry.pixelsPerPoint, "\(name)")
            let labelCanvas = canvas.offsetBy(dx: DeckGeometry.labelCanvasOrigin.x, dy: DeckGeometry.labelCanvasOrigin.y)
            #expect((name.isLabel ? labelCanvas : canvas).contains(layer.rect), "\(name) \(layer.rect)")
        }
    }

    @Test func layersKeepTheirRenderedPlace() throws {
        let layers = try DeckLayers.load()
        let shell = try #require(layers[.shell]).rect
        #expect(shell.insetBy(dx: -0.01, dy: -0.01).contains(DeckGeometry.body))
        let hub = try #require(layers[.reelHub]).rect
        #expect(abs(hub.midX - DeckGeometry.reelLeft.x) < 0.25 && abs(hub.midY - DeckGeometry.reelLeft.y) < 0.25)
        #expect(try #require(layers[.tapeSpan]).rect == DeckGeometry.spanRect)
        let label = try #require(layers[.labelTape]).rect
        #expect(label.maxY > DeckGeometry.body.minY && label.minY < DeckGeometry.body.minY - 15)
    }
}
