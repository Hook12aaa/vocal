import SnapshotTesting
import SwiftUI
import Testing
import VocalCore
@testable import TapeUI

@MainActor
@Suite(.serialized) struct PanelSnapshotTests {
    private func check<V: View>(_ view: V, fileID: StaticString = #fileID, file: StaticString = #filePath,
                                testName: String = #function, line: UInt = #line, column: UInt = #column) {
        assertSnapshot(of: hosted(Bench(sampleData: false) { view }), as: snapshotImage,
                       fileID: fileID, file: file, testName: testName, line: line, column: column)
    }

    @Test func panelWithRecent() {
        check(JCardPanel(model: SettingsFixtures.panel(recent: SettingsFixtures.recent)))
    }

    @Test func panelRecentEmptyOn() {
        check(JCardPanel(model: SettingsFixtures.panel(retention: .oneDay)))
    }

    @Test func panelRecentEmptyOff() {
        check(JCardPanel(model: SettingsFixtures.panel(retention: .off)))
    }

    @Test func panelClipboardNeverAsked() {
        check(JCardPanel(model: SettingsFixtures.panel(recent: SettingsFixtures.recent, clipboard: .turnOn)))
    }

    @Test func panelClipboardTryAgain() {
        check(JCardPanel(model: SettingsFixtures.panel(recent: SettingsFixtures.recent, clipboard: .tryAgain)))
    }

    @Test func panelClipboardAskOrDenied() {
        check(JCardPanel(model: SettingsFixtures.panel(recent: SettingsFixtures.recent, clipboard: .openSettings)))
    }

    @Test func firstRunFresh() {
        check(FirstRunView(model: SettingsFixtures.firstRun(.downloading(0), mic: false, typing: false)))
    }

    @Test func firstRunMicGranted40() {
        check(FirstRunView(model: SettingsFixtures.firstRun(.downloading(0.4), mic: true, typing: false)))
    }

    @Test func firstRunDownloadStopped() {
        check(FirstRunView(model: SettingsFixtures.firstRun(.stopped, mic: true, typing: true)))
    }

    @Test func firstRunTypingStillBlocked() {
        check(FirstRunView(model: SettingsFixtures.firstRun(.finished, mic: true, typing: false, typingStillBlocked: true)))
    }

    @Test func firstRunAllDone() {
        check(FirstRunView(model: SettingsFixtures.firstRun(.finished, mic: true, typing: true)))
    }

    private func checkHistory(_ retention: Retention, entries: Bool, failed: Bool = false, testName: String = #function) async throws {
        let bench = HistoryBench(retention: retention)
        if entries {
            await bench.keepThree()
        }
        let model = bench.model()
        await model.refresh()
        if failed {
            await bench.dictations.failTheNextChange()
            await model.delete(model.rows[0])
        }
        check(HistoryView(model: model).frame(width: 420, height: 560), testName: testName)
    }

    @Test func historyEmptyOn() async throws {
        try await checkHistory(.oneDay, entries: false)
    }

    @Test func historyEmptyOff() async throws {
        try await checkHistory(.off, entries: false)
    }

    @Test func historyThreeEntries() async throws {
        try await checkHistory(.oneWeek, entries: true)
    }

    @Test func historyCouldNotDelete() async throws {
        try await checkHistory(.oneWeek, entries: true, failed: true)
    }
}
