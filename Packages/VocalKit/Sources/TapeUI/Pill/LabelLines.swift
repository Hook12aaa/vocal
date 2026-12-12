struct LabelLines: Equatable {
    let layouts: [[String]]

    init(_ copy: String) {
        if let dash = copy.range(of: " — ") {
            layouts = [[copy], [String(copy[..<dash.lowerBound]) + " —", String(copy[dash.upperBound...])]]
            return
        }
        let spaces = copy.indices.filter { copy[$0] == " " }
        guard let middle = spaces.min(by: { Self.imbalance(copy, $0) < Self.imbalance(copy, $1) }) else {
            layouts = [[copy]]
            return
        }
        layouts = [[copy], [String(copy[..<middle]), String(copy[copy.index(after: middle)...])]]
    }

    private static func imbalance(_ copy: String, _ space: String.Index) -> Int {
        abs(copy.distance(from: copy.startIndex, to: space) - copy.distance(from: space, to: copy.endIndex))
    }
}
