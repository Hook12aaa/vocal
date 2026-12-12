import Foundation

struct HistoryEntryName: Comparable {
    static let fileExtension = "dictation"

    let at: Int64
    let seq: Int

    var id: String {
        "\(at)-\(seq)"
    }

    var fileName: String {
        "\(id).\(Self.fileExtension)"
    }

    var date: Date {
        Self.date(milliseconds: at)
    }

    init(at: Int64, seq: Int) {
        self.at = at
        self.seq = seq
    }

    init?(fileName: String) {
        let suffix = ".\(Self.fileExtension)"
        guard fileName.hasSuffix(suffix) else { return nil }
        self.init(id: String(fileName.dropLast(suffix.count)))
    }

    init?(id: String) {
        let parts = id.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 2, Self.isCanonical(parts[0]), Self.isCanonical(parts[1]),
              let at = Int64(parts[0]), let seq = Int(parts[1]) else { return nil }
        self.init(at: at, seq: seq)
    }

    static func milliseconds(of date: Date) -> Int64 {
        Int64((date.timeIntervalSince1970 * 1000).rounded())
    }

    static func date(milliseconds: Int64) -> Date {
        Date(timeIntervalSince1970: Double(milliseconds) / 1000)
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.at, lhs.seq) < (rhs.at, rhs.seq)
    }

    private static func isCanonical(_ digits: Substring) -> Bool {
        guard let first = digits.first, digits.allSatisfy({ $0.isASCII && $0.isNumber }) else { return false }
        return first != "0" || digits.count == 1
    }
}
