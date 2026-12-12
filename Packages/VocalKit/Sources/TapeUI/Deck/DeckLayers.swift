import CoreGraphics
import Foundation
import ImageIO

private struct DeckLayerError: Error, CustomStringConvertible {
    let description: String
}

public enum DeckLayers {
    static let cache: [DeckLayerName: DeckLayer] = {
        do {
            return try load()
        } catch {
            preconditionFailure("TapeUI's deck layers are broken: \(error)")
        }
    }()

    public static func preload() {
        _ = cache
    }

    static subscript(_ name: DeckLayerName) -> DeckLayer {
        guard let layer = cache[name] else { preconditionFailure("deck layer \(name.rawValue) was not loaded") }
        return layer
    }

    private static let shadowCatcherSpeckle: UInt8 = 1

    static func load() throws -> [DeckLayerName: DeckLayer] {
        var layers: [DeckLayerName: DeckLayer] = [:]
        for name in DeckLayerName.allCases {
            guard let url = Bundle.module.url(forResource: name.rawValue, withExtension: "png") else {
                throw DeckLayerError(description: "\(name.rawValue).png is not in TapeUI's resources")
            }
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
                throw DeckLayerError(description: "\(url.path) does not decode")
            }
            let expected = (Int(DeckGeometry.canvas.width * DeckGeometry.pixelsPerPoint),
                            Int(DeckGeometry.canvas.height * DeckGeometry.pixelsPerPoint))
            guard (image.width, image.height) == expected else {
                throw DeckLayerError(description: "\(name.rawValue).png is \(image.width)×\(image.height), not \(expected.0)×\(expected.1)")
            }
            layers[name] = try trim(image, name)
        }
        return layers
    }

    private static func trim(_ image: CGImage, _ name: DeckLayerName) throws -> DeckLayer {
        let width = image.width, height = image.height
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let full = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
                                   bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let pixels = full.data else {
            throw DeckLayerError(description: "no bitmap for \(name.rawValue)")
        }
        full.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let ppt = DeckGeometry.pixelsPerPoint
        let crop: CGRect
        if name == .tapeSpan {
            let span = DeckGeometry.spanRect
            crop = CGRect(x: span.minX * ppt, y: span.minY * ppt, width: span.width * ppt, height: span.height * ppt)
        } else {
            let bytes = pixels.bindMemory(to: UInt8.self, capacity: width * height * 4)
            var minX = width, minY = height, maxX = -1, maxY = -1
            for y in 0..<height {
                for x in 0..<width where bytes[(y * width + x) * 4 + 3] > shadowCatcherSpeckle {
                    minX = min(minX, x); maxX = max(maxX, x)
                    minY = min(minY, y); maxY = max(maxY, y)
                }
            }
            guard maxX >= 0 else { throw DeckLayerError(description: "\(name.rawValue).png is empty") }
            crop = CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
        }
        guard let whole = full.makeImage(), let cropped = whole.cropping(to: crop),
              let owned = CGContext(data: nil, width: Int(crop.width), height: Int(crop.height), bitsPerComponent: 8,
                                    bytesPerRow: Int(crop.width) * 4, space: space,
                                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            throw DeckLayerError(description: "could not trim \(name.rawValue)")
        }
        owned.draw(cropped, in: CGRect(origin: .zero, size: crop.size))
        guard let trimmed = owned.makeImage() else { throw DeckLayerError(description: "could not trim \(name.rawValue)") }
        let origin = name.isLabel ? DeckGeometry.labelCanvasOrigin : .zero
        return DeckLayer(image: trimmed, rect: CGRect(x: origin.x + crop.minX / ppt, y: origin.y + crop.minY / ppt,
                                                      width: crop.width / ppt, height: crop.height / ppt))
    }
}
