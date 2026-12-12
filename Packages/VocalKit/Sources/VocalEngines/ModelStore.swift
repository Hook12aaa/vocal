import FluidAudio
import Foundation
import VocalCore

public final class ModelStore: Sendable {
    private let root: URL

    public init(root: URL) {
        self.root = root
    }

    public func isInstalled() -> Bool {
        AsrModels.modelsExist(at: modelFolder, version: .v2)
    }

    public func download(progress: @escaping @Sendable (Double) -> Void) async throws {
        _ = try await AsrModels.download(
            to: modelFolder, version: .v2,
            progressHandler: { progress($0.fractionCompleted) })
        guard isInstalled() else { throw ModelStoreError.incompleteDownload }
    }

    public func makeTranscriber() async throws -> any Transcriber {
        guard isInstalled() else { throw TranscriberError.modelMissing }
        return try await ParakeetTranscriber(store: self)
    }

    var modelFolder: URL {
        root.appendingPathComponent("FluidAudio", isDirectory: true)
            .appendingPathComponent(Repo.parakeetV2.folderName, isDirectory: true)
    }
}
