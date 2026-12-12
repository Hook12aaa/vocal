import Testing
import VocalAppCore

struct ModelDownloadProgressTests {
    @Test(arguments: [0.0, 0.5, 1.0])
    func progressInsideZeroToOneIsKept(fraction: Double) throws {
        #expect(try ModelDownloadProgress.checked(fraction) == fraction)
    }

    @Test(arguments: [1.01, -0.1])
    func progressOutsideZeroToOneThrows(fraction: Double) {
        #expect(throws: ModelDownloadError.progressOutOfRange(fraction)) {
            try ModelDownloadProgress.checked(fraction)
        }
    }
}
