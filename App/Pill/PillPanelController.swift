import AppKit
import Combine
import SwiftUI
import TapeUI
import VocalCore

@MainActor
final class PillPanelController {
    private let panel: NSPanel
    private let model: PillViewModel
    private let spot: PillSpot
    private var bottomCentre = NSPoint.zero
    private var placingProgrammatically = false
    private var shrinkTimer: Timer?
    private var shrinkTarget: CGSize?
    private var subscriptions: Set<AnyCancellable> = []

    init(model: PillViewModel, preferences: Preferences, onTap: @escaping () -> Void,
         onJamTap: @escaping (JamReason) -> Void, onMissedTap: @escaping () -> Void) {
        self.model = model
        spot = PillSpot(preferences: preferences)
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.isMovableByWindowBackground = true
        panel.becomesKeyOnlyIfNeeded = true
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        let host = FirstClickHostingView(rootView: PillHost(model: model, onTap: onTap, onJamTap: onJamTap, onMissedTap: onMissedTap))
        host.sizingOptions = []
        panel.contentView = host

        model.$presented
            .sink { [weak self] presented in
                MainActor.assumeIsolated { self?.present(PillView.size(for: presented)) }
            }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: NSWindow.didMoveNotification, object: panel)
            .sink { [weak self] _ in
                MainActor.assumeIsolated { self?.ownerDragged() }
            }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .sink { [weak self] _ in
                MainActor.assumeIsolated { self?.screensChanged() }
            }
            .store(in: &subscriptions)
    }

    func show() {
        bottomCentre = spot.bottomCentre()
        resize(to: PillView.size(for: model.presented))
        panel.orderFrontRegardless()
    }

    private func screensChanged() {
        guard panel.isVisible else { return }
        bottomCentre = spot.bottomCentre()
        resize(to: panel.frame.size)
    }

    private func present(_ size: CGSize) {
        switch PanelSizer.step(current: panel.frame.size, pending: shrinkTarget, target: size) {
        case .resizeNow(let size):
            cancelShrink()
            resize(to: size)
        case .scheduleShrink(let size):
            cancelShrink()
            shrinkTarget = size
            shrinkTimer = Timer.scheduledTimer(withTimeInterval: PillView.shrinkDelay, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.shrinkTimer = nil
                    self.shrinkTarget = nil
                    self.resize(to: size)
                }
            }
        case .keepPending:
            break
        case .cancelPending:
            cancelShrink()
        }
    }

    private func cancelShrink() {
        shrinkTimer?.invalidate()
        shrinkTimer = nil
        shrinkTarget = nil
    }

    private func resize(to size: CGSize) {
        placingProgrammatically = true
        defer { placingProgrammatically = false }
        let frame = NSRect(x: bottomCentre.x - size.width / 2, y: bottomCentre.y, width: size.width, height: size.height)
        panel.setFrame(frame, display: true)
    }

    private func ownerDragged() {
        let moved = NSPoint(x: panel.frame.midX, y: panel.frame.minY)
        guard !placingProgrammatically, moved != bottomCentre, let screen = panel.screen else { return }
        bottomCentre = moved
        spot.remember(bottomCentre, on: screen)
    }
}

private struct PillHost: View {
    @ObservedObject var model: PillViewModel
    let onTap: () -> Void
    let onJamTap: (JamReason) -> Void
    let onMissedTap: () -> Void

    var body: some View {
        PillView(model: model) {
            switch model.presented {
            case .jam(let reason):
                onJamTap(reason)
            case .missed:
                onMissedTap()
            case .idle, .starting, .listening, .reading, .landed, .nothingHeard, .notice:
                onTap()
            }
        }
        .pinnedToWindowBottom()
    }
}

private final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
