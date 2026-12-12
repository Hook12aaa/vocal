import Foundation

public func wordCount(_ text: String) -> Int {
    text.split(whereSeparator: \.isWhitespace).count
}
