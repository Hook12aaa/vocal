enum PrintWindow {
    private static let unleanedTone = 0.5

    static func marks(for motion: TapeMotion, drive: ReelDrive) -> [PrintMark] {
        guard let newest = motion.printCells.last else { return [] }
        let width = TapeMotion.cellWidth
        let firstIndex = Int((motion.sideStart / width).rounded(.down))
        let page = { (cell: PrintCell) in (Int((cell.start / width).rounded()) - firstIndex) / DeckGeometry.stillPrintCells }
        var marks: [PrintMark] = []
        for cell in motion.printCells.reversed() {
            if cell.start + width <= motion.sideStart { break }
            let distance: Double
            if drive.turns {
                distance = motion.travel - (cell.start + width / 2)
                if distance > DeckGeometry.printReach { break }
            } else {
                if page(cell) != page(newest) { break }
                let slot = (Int((cell.start / width).rounded()) - firstIndex) % DeckGeometry.stillPrintCells
                distance = DeckGeometry.stillPrintStart + (Double(slot) + 0.5) * width
            }
            marks.append(PrintMark(distance: distance, level: cell.level, tone: tone(cell.tracks)))
        }
        return marks
    }

    private static func tone(_ tracks: [Double]) -> Double {
        let total = tracks.reduce(0, +)
        guard total > 0 else { return unleanedTone }
        return tracks.enumerated().reduce(0) { $0 + Double($1.offset) * $1.element } / total / Double(tracks.count - 1)
    }
}
