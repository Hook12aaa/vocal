import AppKit
import TapeUI

extension CassetteGlyph {
    static func templateImage(size: NSSize) -> NSImage {
        let image = NSImage(size: size, flipped: true) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.addPath(CassetteGlyph().path(in: rect).cgPath)
            context.fillPath()
            return true
        }
        image.isTemplate = true
        return image
    }
}
