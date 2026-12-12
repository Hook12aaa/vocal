import AppKit
import os
import SwiftUI
import TapeUI
import VocalCore

@MainActor
final class HistoryWindow {
    private static let log = Logger.vocal(.history)
    private static let size = NSSize(width: 420, height: 560)
    private static let shortestHeight = 320.0

    let model: HistoryModel
    private let window: NSWindow

    init(history: DictationHistory, inserter: any TextInserter, describer: HistoryRowDescriber,
         retention: Retention, chooseRetention: @escaping @MainActor (Retention) async throws -> Void) {
        model = HistoryModel(
            dictations: history, retention: retention,
            describe: describer.describe,
            onCopy: { text in
                do {
                    try inserter.copy(text)
                } catch {
                    Self.log.error("Copying a dictation from history failed: \(String(describing: error), privacy: .public)")
                }
            },
            onChooseRetention: chooseRetention)
        window = NSWindow(contentRect: NSRect(origin: .zero, size: Self.size), styleMask: [.titled, .closable, .resizable],
                          backing: .buffered, defer: false)
        window.title = "History"
        window.isReleasedWhenClosed = false
        let host = NSHostingController(rootView: HistoryView(model: model))
        host.sizingOptions = []
        window.contentViewController = host
        window.setContentSize(Self.size)
        window.contentMinSize = NSSize(width: Self.size.width, height: Self.shortestHeight)
        window.contentMaxSize = NSSize(width: Self.size.width, height: .greatestFiniteMagnitude)
        window.center()
    }

    func show() {
        model.clearChangeFailure()
        refresh()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func refresh() {
        Task { await model.refresh() }
    }
}
