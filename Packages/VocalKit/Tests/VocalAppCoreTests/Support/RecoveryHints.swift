import TestFixtures
import VocalAppCore

@MainActor
final class RecoveryHints {
    let sleeps = HeldSleeps()
    private(set) var shown = 0
    private var begunSleeps = 0
    private var endedSleeps = 0

    func watch() -> TypingRecoveryWatch {
        TypingRecoveryWatch(
            sleep: { @MainActor [sleeps] duration in
                self.begunSleeps += 1
                await sleeps.sleep(duration)
                self.endedSleeps += 1
            },
            onDue: { self.shown += 1 })
    }

    func releaseAndSettle() async throws {
        await sleeps.release()
        try await eventually { endedSleeps == begunSleeps }
    }

    func runOneHintThrough(_ watch: TypingRecoveryWatch) async throws {
        await sleeps.release()
        watch.askStarted()
        watch.returnedToVocal(typingGranted: false)
        try await eventually { shown > 0 && endedSleeps == begunSleeps }
    }
}
