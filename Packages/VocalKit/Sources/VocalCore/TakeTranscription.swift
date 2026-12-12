import Foundation

@MainActor
final class TakeTranscription {
    private let transcriber: any Transcriber
    private var readingAttempt: UUID?

    init(transcriber: any Transcriber) {
        self.transcriber = transcriber
    }

    func text(of fileURL: URL, presenting: @escaping @MainActor (Double?) -> Void) async throws -> String {
        defer { readingAttempt = nil }
        do {
            return try await attempt(fileURL, presenting: presenting)
        } catch TranscriberError.modelMissing {
            throw TranscriberError.modelMissing
        } catch {
            return try await attempt(fileURL, presenting: presenting)
        }
    }

    private func attempt(_ fileURL: URL, presenting: @escaping @MainActor (Double?) -> Void) async throws -> String {
        let attempt = UUID()
        readingAttempt = attempt
        presenting(nil)
        return try await transcriber.transcribe(fileURL: fileURL) { [weak self] progress in
            Task { @MainActor in self?.forward(progress, from: attempt, to: presenting) }
        }
    }

    private func forward(_ progress: Double?, from attempt: UUID, to presenting: @MainActor (Double?) -> Void) {
        guard readingAttempt == attempt else { return }
        presenting(progress)
    }
}
