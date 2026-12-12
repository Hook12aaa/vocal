import FluidAudio
import Foundation
import VocalCore

actor ParakeetTranscriber: Transcriber {
    private let store: ModelStore
    private let asr: AsrManager

    init(store: ModelStore) async throws {
        self.store = store
        let models = try AsrModels.loadLocal(from: store.modelFolder, version: .v2)
        asr = AsrManager(config: .default)
        try await asr.loadModels(models)
    }

    func transcribe(fileURL: URL, progress: @escaping @Sendable (Double?) -> Void) async throws -> String {
        guard store.isInstalled() else { throw TranscriberError.modelMissing }
        progress(nil)
        var state = TdtDecoderState.make(decoderLayers: await asr.decoderLayerCount)
        let result = try await asr.transcribe(fileURL, decoderState: &state)
        return result.text
    }
}
