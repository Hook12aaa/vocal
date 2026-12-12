import CoreGraphics
import SwiftUI

enum DeckGeometry {
    static let pixelsPerPoint = 4.0
    static let canvas = CGSize(width: 176, height: 96)
    static let labelCanvasOrigin = CGPoint(x: 0, y: -36)
    static let reelLeft = CGPoint(x: 34, y: 30)
    static let reelSpacing = 108.0
    static let reelRight = CGPoint(x: reelLeft.x + reelSpacing, y: reelLeft.y)
    static let guideLeft = CGPoint(x: 58, y: 41.75)
    static let guideRight = CGPoint(x: 118, y: 41.75)
    static let spanRect = CGRect(x: 68, y: 40, width: 40, height: 3.5)
    static let headGap = CGPoint(x: 88, y: 41.75)
    static let printReach = 58.0
    static let stillPrintStart = 5.0
    static let stillPrintCells = 12
    static let body = CGRect(x: 13, y: 10, width: 150, height: 40)
    static let frame = CGRect(x: 10, y: 7, width: 156, height: 50)
    static let idleScale = 64.0 / 150.0
    static let scaleAnchor = UnitPoint(x: 0.5, y: (body.maxY - frame.minY) / frame.height)
    static let queueMark = CGRect(x: 146.6, y: 11.2, width: 1.6, height: 2.6)
    static let queueMarkPitch = 3.4
}
