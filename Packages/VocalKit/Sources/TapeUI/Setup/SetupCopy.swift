public enum SetupCopy {
    public static func gettingReady(_ fraction: Double) -> String {
        "Getting ready… \(Int((fraction * 100).rounded(.down)))%"
    }
}
