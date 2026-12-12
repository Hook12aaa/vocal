import CoreGraphics

enum PillFrame {
    static let deck = DeckGeometry.frame
    static let labelTapeRoom = 18.0
    static let labelled = CGRect(x: deck.minX, y: -labelTapeRoom, width: deck.width, height: deck.maxY + labelTapeRoom)
    static let idle = CGSize(width: (deck.width * DeckGeometry.idleScale).rounded(.up),
                             height: ((DeckGeometry.body.maxY - deck.minY) * DeckGeometry.idleScale).rounded(.up)
                                 + deck.maxY - DeckGeometry.body.maxY)
}
