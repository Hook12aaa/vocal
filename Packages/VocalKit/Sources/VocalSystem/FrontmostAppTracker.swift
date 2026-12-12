import AppKit
import os
import VocalCore

public struct FrontmostAppTracker: FocusTracker {
    private static let log = Logger.vocal(.history)
    private static let longestWaitForTheAppToComeForward: Duration = .seconds(1)
    private static let frontmostCheckInterval: Duration = .milliseconds(20)

    private let ownBundleID: String

    public init(ownBundleID: String) {
        self.ownBundleID = ownBundleID
    }

    public func frontmost() -> FocusTarget? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        return Self.target(bundleID: app.bundleIdentifier, pid: app.processIdentifier, ownBundleID: ownBundleID)
    }

    static func target(bundleID: String?, pid: pid_t, ownBundleID: String) -> FocusTarget? {
        guard let bundleID, bundleID != ownBundleID else { return nil }
        return FocusTarget(bundleID: bundleID, pid: pid)
    }
}

extension FrontmostAppTracker {
    @MainActor
    public func bringForward(_ target: FocusTarget) async {
        guard let app = NSRunningApplication(processIdentifier: target.pid) else {
            Self.log.notice("The app in front before the panel has quit")
            return
        }
        NSApp.yieldActivation(to: app)
        app.activate()
        let deadline = ContinuousClock.now + Self.longestWaitForTheAppToComeForward
        while NSWorkspace.shared.frontmostApplication?.processIdentifier != target.pid {
            guard ContinuousClock.now < deadline else {
                Self.log.notice("The app in front before the panel did not come forward within a second")
                return
            }
            do {
                try await Task.sleep(for: Self.frontmostCheckInterval)
            } catch {
                preconditionFailure("waiting for an app to come forward is never cancelled: \(error)")
            }
        }
    }
}
