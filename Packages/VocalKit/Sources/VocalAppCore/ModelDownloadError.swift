import Foundation

public enum ModelDownloadError: LocalizedError, Equatable {
    case progressOutOfRange(Double)

    public var errorDescription: String? {
        switch self {
        case .progressOutOfRange(let fraction):
            "The download reported \(fraction) of the speech model done, outside 0–1, so the download was stopped."
        }
    }
}
