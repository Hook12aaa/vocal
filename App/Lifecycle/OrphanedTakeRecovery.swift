import Foundation
import os
import VocalCore

@MainActor
struct OrphanedTakeRecovery {
    private static let log = Logger.vocal(.takes)

    let takeStore: TakeStore
    let controller: DictationController

    func run() {
        do {
            if try takeStore.markOrphansFailedOldestFirst() > 0 {
                controller.report(.transcriptionFailed)
            }
        } catch {
            Self.log.error("Recovering unfinished takes failed: \(String(describing: error), privacy: .public)")
            controller.report(.storageFailed)
        }
    }
}
