import os
import TestFixtures
import VocalCore

final class InterruptionLog: Sendable {
    private let interruptions = OSAllocatedUnfairLock<[RecorderInterruption]>(initialState: [])

    func record(_ interruption: RecorderInterruption) {
        interruptions.withLock { $0.append(interruption) }
    }

    var all: [RecorderInterruption] {
        interruptions.withLock { $0 }
    }

    @discardableResult
    func waitForFirst() async throws -> RecorderInterruption {
        try await eventually { !all.isEmpty }
        return all[0]
    }
}
