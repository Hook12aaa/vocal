import KeyboardShortcuts
import TapeUI
import VocalCore
import VocalSystem

@MainActor
final class LaunchedApp {
    let quitDrain: QuitDrain
    private let signposts: ResponsivenessSignposts
    private let environment: AppEnvironment
    private let pillFeed: PillFeed
    private let pillPanel: PillPanelController
    private let panelPresenter: JCardPanelPresenter
    private let menuBar: MenuBarController
    private let firstRunFlow: FirstRunFlow
    private let jamFixer: JamFixer
    private let historyExpiry: HistoryExpiry
    private let historyWindow: HistoryWindow

    init(signposts: ResponsivenessSignposts) throws {
        let environment = try AppEnvironment(defaults: .standard)
        self.environment = environment
        self.signposts = signposts

        let pillFeed = PillFeed(pill: environment.pill, controller: environment.controller, library: environment.library)
        self.pillFeed = pillFeed
        signposts.follow(environment.controller)
        let launchedRelay = WeakRelay<LaunchedApp>()
        let pillPanel = PillPanelController(
            model: environment.pill, preferences: environment.preferences, onTap: { launchedRelay.target?.toggleDictation() },
            onJamTap: { launchedRelay.target?.fixJam($0) }, onMissedTap: { launchedRelay.target?.showPanel() })
        self.pillPanel = pillPanel

        let historyExpiry = HistoryExpiry(history: environment.history, preferences: environment.preferences, clock: SystemClock())
        self.historyExpiry = historyExpiry
        let describer = HistoryRowDescriber(clock: SystemClock(), calendar: .autoupdatingCurrent, appName: InstalledAppName.of)
        let historyWindow = HistoryWindow(
            history: environment.history, inserter: environment.inserter, describer: describer,
            retention: environment.preferences.retentionSetting.read(), chooseRetention: { try await historyExpiry.choose($0) })
        self.historyWindow = historyWindow

        let menuRelay = WeakRelay<MenuBarController>()
        let panelPresenter = JCardPanelPresenter(
            recorder: environment.recorder, preferences: environment.preferences, history: environment.history, describer: describer,
            permissions: environment.permissions,
            handoff: MenuBarHandoff(
                onInsert: { menuRelay.target?.insert($0) }, onCopy: { menuRelay.target?.copy($0) },
                onAllHistory: { menuRelay.target?.showAllHistory() }))
        self.panelPresenter = panelPresenter
        let menuBar = MenuBarController(
            panelPresenter: panelPresenter, focus: environment.frontmostTracker, controller: environment.controller,
            inserter: environment.inserter, historyWindow: historyWindow)
        menuRelay.target = menuBar
        self.menuBar = menuBar

        let firstRunFlow = FirstRunFlow(
            library: environment.library, permissions: environment.permissions, typingPrompt: environment.typingPrompt,
            recorder: environment.recorder, controller: environment.controller, pillPanel: pillPanel, signposts: signposts)
        self.firstRunFlow = firstRunFlow

        let jamFixer = JamFixer(
            permissions: environment.permissions, typingPrompt: environment.typingPrompt, controller: environment.controller,
            takesRoot: environment.directories.takes, showFirstRun: { firstRunFlow.showFirstRun() }, showPanel: { menuBar.showPanel() })
        self.jamFixer = jamFixer

        let quitDrain = QuitDrain(controller: environment.controller)
        self.quitDrain = quitDrain

        launchedRelay.target = self
    }

    func start() {
        OrphanedTakeRecovery(takeStore: environment.takeStore, controller: environment.controller).run()
        environment.recorder.prepareIfGranted()
        environment.historyChanges.listen { [weak historyWindow, weak panelPresenter] in
            historyWindow?.refresh()
            panelPresenter?.refreshRecent()
        }
        historyExpiry.start()
        KeyboardShortcuts.onKeyDown(for: .toggleDictation) { [weak self] in self?.shortcutPressed() }
        firstRunFlow.begin()
    }

    private func shortcutPressed() {
        if !environment.controller.isRecording, firstRunFlow.setupInFront {
            firstRunFlow.showFirstRun()
            return
        }
        toggleDictation()
    }

    private func toggleDictation() {
        signposts.toggling(whileRecording: environment.controller.isRecording)
        environment.controller.toggle()
    }

    private func fixJam(_ reason: JamReason) {
        jamFixer.fix(reason)
    }

    private func showPanel() {
        menuBar.showPanel()
    }
}
