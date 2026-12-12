import Testing
import VocalCore
@testable import VocalSystem

@Suite struct FrontmostAppTrackerTests {
    @Test func anotherAppIsTheTarget() {
        let target = FrontmostAppTracker.target(bundleID: "com.example.notes", pid: 42, ownBundleID: "io.github.vocal.Vocal")
        #expect(target == FocusTarget(bundleID: "com.example.notes", pid: 42))
    }

    @Test func vocalItselfIsNeverTheTarget() {
        let target = FrontmostAppTracker.target(bundleID: "io.github.vocal.Vocal", pid: 42, ownBundleID: "io.github.vocal.Vocal")
        #expect(target == nil)
    }

    @Test func anAppWithoutBundleIDIsNotATarget() {
        #expect(FrontmostAppTracker.target(bundleID: nil, pid: 42, ownBundleID: "io.github.vocal.Vocal") == nil)
    }
}
