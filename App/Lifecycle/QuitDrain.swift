import AppKit
import os
import VocalCore

@MainActor
final class QuitDrain {
    private static let waitBeforeLeavingTakesForNextLaunch: TimeInterval = 30
    private static let log = Logger.vocal(.takes)

    private let controller: DictationController
    private var quitAnswered = false

    init(controller: DictationController) {
        self.controller = controller
    }

    func reply() -> NSApplication.TerminateReply {
        guard controller.hasUnfinishedTakes else { return .terminateNow }
        Task {
            await controller.finishTakes()
            answerQuit()
        }
        Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(Self.waitBeforeLeavingTakesForNextLaunch), clock: .suspending)
            } catch {
                preconditionFailure("quit drain wait failed: \(error)")
            }
            guard let self, !self.quitAnswered else { return }
            Self.log.error("Quit after \(Self.waitBeforeLeavingTakesForNextLaunch, privacy: .public) s with takes unfinished; they are recovered at next launch")
            self.answerQuit()
        }
        return .terminateLater
    }

    private func answerQuit() {
        guard !quitAnswered else { return }
        quitAnswered = true
        NSApp.reply(toApplicationShouldTerminate: true)
    }
}
