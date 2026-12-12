import Foundation
import Testing
import VocalCore

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ControllerLatencyTests {
    @Test("click → listening and stop → typed stay far below the spec's 200 ms and 1 s budgets",
          .enabled(if: ProcessInfo.processInfo.environment["VOCAL_TIMING_TESTS"] == "1",
                   "wall-clock timing needs the main actor to itself: VOCAL_TIMING_TESTS=1 swift test --filter controllerAddsAlmostNothing"))
    func controllerAddsAlmostNothingToStartOrStop() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX])
        let clock = ContinuousClock()
        var url: URL?
        let clickToListening = try await clock.measure {
            url = try await h.startListening(number: 1).1
        }
        #expect(h.controller.isRecording)
        await h.transcriber.resolve(try #require(url), with: .success("two words"))
        let stopToTyped = try await clock.measure {
            h.controller.toggle()
            #expect(!h.controller.isRecording)
            try await h.waitForState(.landed(words: 2, typed: true))
        }
        #expect(clickToListening < .milliseconds(50), "click → listening took \(clickToListening)")
        #expect(stopToTyped < .milliseconds(50), "stop → typed took \(stopToTyped)")
    }
}
