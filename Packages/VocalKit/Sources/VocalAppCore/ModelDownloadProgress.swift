public enum ModelDownloadProgress {
    public static func checked(_ fraction: Double) throws -> Double {
        guard (0...1).contains(fraction) else { throw ModelDownloadError.progressOutOfRange(fraction) }
        return fraction
    }
}
