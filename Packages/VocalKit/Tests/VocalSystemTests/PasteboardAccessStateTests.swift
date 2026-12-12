import AppKit
import Foundation
import Testing
import VocalCore
@testable import VocalSystem

struct PasteboardAccessStateTests {
    @available(macOS 15.4, *)
    @Test func neverAskedWhileMacOSStillHasTheDefault() {
        #expect(PasteboardAccessState.of(NSPasteboard.AccessBehavior.default) == .neverAsked)
    }

    @available(macOS 15.4, *)
    @Test func askMeansThePersonHasToAllowItInSystemSettings() {
        #expect(PasteboardAccessState.of(NSPasteboard.AccessBehavior.ask) == .askOrDenied)
    }

    @available(macOS 15.4, *)
    @Test func alwaysDenyMeansThePersonHasToAllowItInSystemSettings() {
        #expect(PasteboardAccessState.of(NSPasteboard.AccessBehavior.alwaysDeny) == .askOrDenied)
    }

    @available(macOS 15.4, *)
    @Test func alwaysAllowIsAllowed() {
        #expect(PasteboardAccessState.of(NSPasteboard.AccessBehavior.alwaysAllow) == .allowed)
    }

    @Test func belowMacOS15Point4ReadsAreAlwaysSilent() {
        let pasteboard = NSPasteboard(name: NSPasteboard.Name("vocal.tests.\(UUID().uuidString)"))
        defer { pasteboard.releaseGlobally() }

        let state = PasteboardAccessState.of(pasteboard, on: OperatingSystemVersion(majorVersion: 15, minorVersion: 3, patchVersion: 2))

        #expect(state == .allowed)
    }

    @Test(arguments: [(PasteboardAccessState.allowed, true), (.neverAsked, false), (.askOrDenied, false)])
    func onlyAllowedReadsSilently(state: PasteboardAccessState, readsSilently: Bool) {
        #expect(state.readsSilently == readsSilently)
    }
}
