public enum SetupDownload: Equatable, Sendable {
    case downloading(Double)
    case finished
    case stopped
}
