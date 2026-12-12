import CoreGraphics
import SwiftUI

struct DeckLayer: Sendable {
    let image: CGImage
    let rect: CGRect

    var drawable: Image { Image(decorative: image, scale: DeckGeometry.pixelsPerPoint) }
}
