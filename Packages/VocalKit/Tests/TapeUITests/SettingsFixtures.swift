import SwiftUI
import VocalCore
@testable import TapeUI

struct ShortcutStandIn: View {
    var body: some View {
        HStack(spacing: 5) {
            key("⌥")
            key("Space")
        }
    }

    private func key(_ legend: String) -> some View {
        Text(legend)
            .font(TapeType.body(12).weight(.semibold))
            .foregroundStyle(Brand.ink)
            .padding(.horizontal, 8)
            .frame(height: 22)
            .background {
                ZStack(alignment: .bottom) {
                    RoundedRectangle(cornerRadius: 3).fill(Brand.ink)
                    RoundedRectangle(cornerRadius: 3).fill(Color.white).padding(.bottom, 2.5).padding(1)
                }
            }
    }
}

@MainActor
enum SettingsFixtures {
    static let recent = [
        HistoryRow(id: "4", time: "14:05", app: "Slack", text: "Ship it 🚀 today"),
        HistoryRow(id: "3", time: "Yesterday 21:17", app: "TextEdit",
                   text: "Dear Sam, the tape is in the post. It should reach you by Thursday, and if it doesn't, call me and I'll send another."),
        HistoryRow(id: "2", time: "4 Dec 09:30", app: nil, text: "no app was in front for this one"),
        HistoryRow(id: "1", time: "4 Dec 09:12", app: "Notes", text: "a fourth one the panel leaves for All history"),
    ]

    static func panel(selectedMicID: String? = "BuiltInMicrophoneDevice", recent: [HistoryRow] = [],
                      retention: Retention = .oneDay, clipboard: ClipboardAskState = .hidden) -> JCardPanelModel {
        JCardPanelModel(mics: [MicChoice(id: "BuiltInMicrophoneDevice", name: "MacBook Pro Microphone"),
                               MicChoice(id: "LogitechBRIO", name: "Logitech BRIO")],
                        selectedMicID: selectedMicID, recent: recent, retention: retention, clipboard: clipboard,
                        shortcutRecorder: AnyView(ShortcutStandIn()),
                        actions: JCardPanelActions(
                            onSelectMic: { _ in }, onTurnOnClipboard: {}, onOpenClipboardSettings: {},
                            onInsert: { _ in }, onCopy: { _ in }, onAllHistory: {}, onQuit: {}))
    }

    static func firstRun(_ download: SetupDownload, mic: Bool, typing: Bool,
                         typingStillBlocked: Bool = false) -> FirstRunModel {
        let model = FirstRunModel(download: download, micGranted: mic, typingGranted: typing,
                                  actions: FirstRunActions(onAllowMic: {}, onAllowTyping: {}, onRetryDownload: {}))
        model.typingStillBlocked = typingStillBlocked
        return model
    }

    static var allPanels: [(name: String, model: JCardPanelModel)] {
        [("chosen", panel()), ("unplugged", panel(selectedMicID: "Gone")), ("recent", panel(recent: recent)),
         ("history off", panel(retention: .off)), ("clipboard never asked", panel(clipboard: .turnOn)),
         ("clipboard try again", panel(clipboard: .tryAgain)), ("clipboard ask or denied", panel(clipboard: .openSettings))]
    }

    static var allFirstRuns: [(name: String, model: FirstRunModel)] {
        let downloads: [SetupDownload] = [.downloading(0), .downloading(0.4), .finished, .stopped]
        return downloads.flatMap { download in
            [(false, false), (true, false), (false, true), (true, true)].map { mic, typing in
                ("\(download) mic:\(mic) typing:\(typing)", firstRun(download, mic: mic, typing: typing))
            }
        } + [("typing still blocked", firstRun(.downloading(0.4), mic: true, typing: false, typingStillBlocked: true))]
    }
}
