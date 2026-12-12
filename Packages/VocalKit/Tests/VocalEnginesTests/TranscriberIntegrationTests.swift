import Foundation
import os
import Testing
import TestFixtures
import VocalCore
import VocalEngines

private let modelTestsEnabled = ProcessInfo.processInfo.environment["VOCAL_MODEL_TESTS"] == "1"

@Suite(.enabled(if: modelTestsEnabled, "set VOCAL_MODEL_TESTS=1 and VOCAL_MODELS_ROOT to run"), .serialized)
struct TranscriberIntegrationTests {
    @Test func parakeetTranscribesFixture() async throws {
        let text = try await transcribeTimed(fileURL: Fixture.sampleWAV)
        expectFixtureContent(text)
    }

    @Test func parakeetHandlesFiveMinutes() async throws {
        try await expectLongTakeKeepsWords()
    }
}

private func modelsRoot() throws -> URL {
    let path = try #require(
        ProcessInfo.processInfo.environment["VOCAL_MODELS_ROOT"],
        "VOCAL_MODELS_ROOT must name the folder the integration tests download models into")
    return URL(fileURLWithPath: path, isDirectory: true)
}

private func transcribeTimed(fileURL: URL) async throws -> String {
    let store = ModelStore(root: try modelsRoot())
    let clock = ContinuousClock()
    if !store.isInstalled() {
        let downloadTime = try await clock.measure {
            try await store.download { _ in }
        }
        print("[parakeet] download: \(downloadTime)")
    }
    #expect(store.isInstalled())

    var transcriber: (any Transcriber)?
    let loadTime = try await clock.measure {
        transcriber = try await store.makeTranscriber()
    }
    let loaded = try #require(transcriber)

    let progressValues = ProgressLog()
    var text = ""
    let transcribeTime = try await clock.measure {
        text = try await loaded.transcribe(fileURL: fileURL) { progressValues.append($0) }
    }
    print("[parakeet] load: \(loadTime), transcribe \(fileURL.lastPathComponent): \(transcribeTime), "
        + "progress: \(progressValues.values), text: \(text)")
    return text
}

private func expectFixtureContent(_ text: String) {
    let lowered = text.lowercased()
    #expect(lowered.contains("design review"))
    #expect(lowered.contains("three") || lowered.contains(" 3 "), "the engine writes the spoken number as a numeral")
    #expect(lowered.contains("recording flow"))
}

private func expectLongTakeKeepsWords() async throws {
    let source = try String(contentsOf: Fixture.longDictationText, encoding: .utf8)
    let longTake = FileManager.default.temporaryDirectory
        .appendingPathComponent("long-dictation-\(UUID().uuidString).wav")
    defer {
        do {
            try FileManager.default.removeItem(at: longTake)
        } catch {
            Issue.record("failed to remove \(longTake.path): \(error)")
        }
    }
    try speak(Fixture.longDictationText, to: longTake)

    let text = try await transcribeTimed(fileURL: longTake)

    let spoken = normalisedWords(source)
    let heard = normalisedWords(text)
    let inOrder = longestCommonSubsequence(spoken, heard)
    let coverage = Double(inOrder) / Double(spoken.count)
    print("[parakeet] long take: \(inOrder) of \(spoken.count) source words heard in order (\(coverage)); "
        + "transcript has \(heard.count) words")
    #expect(coverage >= 0.95)
}

private func normalisedWords(_ text: String) -> [String] {
    let spellOut = NumberFormatter()
    spellOut.numberStyle = .spellOut
    spellOut.locale = Locale(identifier: "en_US")
    let separated = String(text.lowercased().compactMap { character -> Character? in
        if character == "'" || character == "\u{2019}" { return nil }
        return character.isLetter || character.isNumber ? character : " "
    })
    return separated.split(separator: " ").flatMap { token -> [String] in
        guard let number = Int(token), let spelled = spellOut.string(from: NSNumber(value: number)) else {
            return [String(token)]
        }
        return spelled.split(whereSeparator: { $0 == " " || $0 == "-" }).map(String.init)
    }
}

private func longestCommonSubsequence(_ a: [String], _ b: [String]) -> Int {
    var previous = [Int](repeating: 0, count: b.count + 1)
    for x in a {
        var current = [0]
        current.reserveCapacity(b.count + 1)
        for (j, y) in b.enumerated() {
            current.append(x == y ? previous[j] + 1 : max(previous[j + 1], current[j]))
        }
        previous = current
    }
    return previous[b.count]
}

private func speak(_ textFile: URL, to url: URL) throws {
    let say = Process()
    say.executableURL = URL(fileURLWithPath: "/usr/bin/say")
    say.arguments = ["-v", "Daniel", "-r", "175", "-o", url.path, "--data-format=LEI16@16000", "-f", textFile.path]
    try say.run()
    say.waitUntilExit()
    try #require(say.terminationStatus == 0, "say exited with \(say.terminationStatus)")
}

private final class ProgressLog: Sendable {
    private let storage = OSAllocatedUnfairLock<[Double?]>(initialState: [])

    func append(_ value: Double?) {
        storage.withLock { $0.append(value) }
    }

    var values: [Double?] { storage.withLock { $0 } }
}
