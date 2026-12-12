import AppKit
import Foundation
import Testing

func namedPasteboard() -> NSPasteboard {
    NSPasteboard(name: NSPasteboard.Name("vocal.tests.\(UUID().uuidString)"))
}

func copyStringAndImage(to pasteboard: NSPasteboard) throws {
    let rep = try #require(NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: 2, pixelsHigh: 2, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
    let png = try #require(rep.representation(using: .png, properties: [:]))
    let words = NSPasteboardItem()
    #expect(words.setString("what I had copied", forType: .string))
    #expect(words.setData(Data("<b>what I had copied</b>".utf8), forType: .html))
    let image = NSPasteboardItem()
    #expect(image.setData(png, forType: .png))
    pasteboard.clearContents()
    #expect(pasteboard.writeObjects([words, image]))
}

func contents(of pasteboard: NSPasteboard) throws -> [[String: Data]] {
    try #require(pasteboard.pasteboardItems).map { item in
        try Dictionary(uniqueKeysWithValues: item.types.map { type in
            (type.rawValue, try #require(item.data(forType: type)))
        })
    }
}
