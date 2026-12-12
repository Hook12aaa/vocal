import AppKit
import Combine
import SwiftUI
import TapeUI
import VocalAppCore
import VocalCore
import VocalSystem

@MainActor
final class FirstRunWindow: NSObject, NSWindowDelegate {
    private static let pollIntervalForPermissionsWithoutChangeNotifications: Duration = .seconds(1)
    private static let readyMessageReadingTime: Duration = .milliseconds(1_500)

    private let window: NSWindow
    private let model: FirstRunModel
    private let permissions: SystemPermissions
    private let typingPrompt: TypingPrompt
    private let onGranted: (Permission) -> Void
    private let onClose: () -> Void
    private let permissionPoll: PermissionPoll
    private let typingRecovery: TypingRecoveryWatch
    private var closing: Task<Void, Never>?
    private var subscriptions: Set<AnyCancellable> = []

    init(library: ModelLibrary, permissions: SystemPermissions, typingPrompt: TypingPrompt,
         onGranted: @escaping (Permission) -> Void, onClose: @escaping () -> Void) {
        self.permissions = permissions
        self.typingPrompt = typingPrompt
        self.onGranted = onGranted
        self.onClose = onClose
        let relay = WeakRelay<FirstRunWindow>()
        model = FirstRunModel(
            download: library.download, micGranted: permissions.micGranted, typingGranted: permissions.typingGranted,
            actions: FirstRunActions(
                onAllowMic: { relay.target?.allowMic() },
                onAllowTyping: { relay.target?.allowTyping() },
                onRetryDownload: { library.retryDownload() }))
        permissionPoll = PermissionPoll(every: Self.pollIntervalForPermissionsWithoutChangeNotifications) {
            relay.target?.refreshPermissions()
        }
        typingRecovery = TypingRecoveryWatch(sleep: { try await Task.sleep(for: $0, clock: .suspending) }) {
            relay.target?.typingRecoveryDue()
        }
        window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        super.init()
        relay.target = self
        window.title = "Vocal"
        window.isReleasedWhenClosed = false
        window.contentViewController = NSHostingController(rootView: FirstRunView(model: model))
        window.delegate = self
        library.$download
            .sink { [weak self] download in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.model.download = download
                    self.closeOnceReady()
                }
            }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in
                MainActor.assumeIsolated { self?.returnedToVocal() }
            }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)
            .sink { [weak self] _ in
                MainActor.assumeIsolated { self?.typingRecovery.cancelPendingHint() }
            }
            .store(in: &subscriptions)
    }

    func show() {
        window.center()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        refreshPermissions()
        permissionPoll.start()
    }

    func windowWillClose(_ notification: Notification) {
        permissionPoll.stop()
        closing?.cancel()
        closing = nil
        typingRecovery.cancelPendingHint()
        onClose()
    }

    private func refreshPermissions() {
        let mic = permissions.micGranted
        let typing = permissions.typingGranted
        let newlyGranted = GrantedPermissions(mic: mic, typing: typing)
            .newlyGranted(since: GrantedPermissions(mic: model.micGranted, typing: model.typingGranted))
        model.micGranted = mic
        model.typingGranted = typing
        if typing {
            typingRecovery.typingGranted()
            model.typingStillBlocked = false
        }
        newlyGranted.forEach(onGranted)
        closeOnceReady()
    }

    private func closeOnceReady() {
        guard model.isReady, closing == nil else { return }
        closing = Task { [weak self] in
            do {
                try await Task.sleep(for: Self.readyMessageReadingTime)
            } catch {
                precondition(error is CancellationError, "ready hold sleep failed: \(error)")
                return
            }
            self?.window.close()
        }
    }

    private func allowTyping() {
        guard typingPrompt.askUnlessTooSoon() else { return }
        model.typingStillBlocked = false
        typingRecovery.askStarted()
        refreshPermissions()
    }

    private func returnedToVocal() {
        typingRecovery.returnedToVocal(typingGranted: model.typingGranted)
    }

    private func typingRecoveryDue() {
        refreshPermissions()
        guard !model.typingGranted else { return }
        model.typingStillBlocked = true
    }

    private func allowMic() {
        Task {
            await permissions.askForMic()
            refreshPermissions()
        }
    }
}
