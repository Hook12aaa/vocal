struct TakeStrip: Equatable {
    static let binWidth = 2.0

    let length: Double
    let bins: [[Double]?]

    init(unprintedLength: Double) {
        length = unprintedLength
        bins = []
    }

    init(cells: [PrintCell], travel: Double, maxLength: Double) {
        length = min(travel, maxLength)
        guard length > 0 else {
            bins = []
            return
        }
        let count = Int((length / Self.binWidth).rounded(.up))
        let scale = length / travel
        var sums = Array(repeating: [Double](repeating: 0, count: TapeMotion.trackCount), count: count)
        var weights = Array(repeating: 0, count: count)
        for cell in cells {
            let bin = min(count - 1, Int(cell.start * scale / Self.binWidth))
            for track in cell.tracks.indices { sums[bin][track] += cell.tracks[track] }
            weights[bin] += 1
        }
        bins = (0..<count).map { bin in
            weights[bin] == 0 ? nil : sums[bin].map { $0 / Double(weights[bin]) }
        }
    }
}
