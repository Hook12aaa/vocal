import AppKit
import os
import SwiftUI
import TapeUI
import VocalCore
import VocalSystem

@MainActor
final class MenuBarController: NSObject {
    private static let log = Logger.vocal(.history)

    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let popover = NSPopover()
    private let panelPresenter: JCardPanelPresenter
    private let focus: FrontmostAppTracker
    private let controller: DictationController
    private let inserter: any TextInserter
    private let historyWindow: HistoryWindow
    private var appBeforePanel: FocusTarget?

    init(panelPresenter: JCardPanelPresenter, focus: FrontmostAppTracker, controller: DictationController, inserter: any TextInserter,
         historyWindow: HistoryWindow) {
        self.panelPresenter = panelPresenter
        self.focus = focus
        self.controller = controller
        self.inserter = inserter
        self.historyWindow = historyWindow
        super.init()
        popover.behavior = .transient
        let host = NSHostingController(rootView: JCardPanel(model: panelPresenter.model))
        host.sizingOptions = [.preferredContentSize]
        popover.contentViewController = host
        let button = statusButton
        let glyph = CassetteGlyph.templateImage(size: NSSize(width: 18, height: 18))
        glyph.accessibilityDescription = CassetteGlyph.accessibilityLabel
        button.image = glyph
        button.setAccessibilityLabel(CassetteGlyph.accessibilityLabel)
        button.toolTip = CassetteGlyph.accessibilityLabel
        button.target = self
        button.action = #selector(togglePanel)
    }

    func showPanel() {
        appBeforePanel = focus.frontmost()
        panelPresenter.refresh()
        NSApp.activate()
        popover.show(relativeTo: statusButton.bounds, of: statusButton, preferredEdge: .minY)
    }

    func insert(_ text: String) {
        let target = appBeforePanel
        popover.performClose(nil)
        Task {
            if let target {
                await focus.bringForward(target)
            }
            await controller.reinsert(text)
        }
    }

    func copy(_ text: String) {
        do {
            try inserter.copy(text)
        } catch {
            Self.log.error("Copying a dictation from the panel failed: \(String(describing: error), privacy: .public)")
        }
        popover.performClose(nil)
    }

    func showAllHistory() {
        popover.performClose(nil)
        historyWindow.show()
    }

    @objc private func togglePanel() {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            showPanel()
        }
    }

    private var statusButton: NSStatusBarButton {
        guard let button = item.button else { preconditionFailure("a status item made by NSStatusBar always has a button") }
        return button
    }
}
