import SwiftUI
import VocalCore

@MainActor
public final class JCardPanelModel: ObservableObject {
    @Published public var mics: [MicChoice]
    @Published public var selectedMicID: String?
    @Published public var recent: [HistoryRow]
    @Published public var retention: Retention
    @Published public var clipboard: ClipboardAskState
    public let shortcutRecorder: AnyView
    public let actions: JCardPanelActions

    public init(mics: [MicChoice], selectedMicID: String?, recent: [HistoryRow], retention: Retention, clipboard: ClipboardAskState,
                shortcutRecorder: AnyView, actions: JCardPanelActions) {
        self.mics = mics
        self.selectedMicID = selectedMicID
        self.recent = recent
        self.retention = retention
        self.clipboard = clipboard
        self.shortcutRecorder = shortcutRecorder
        self.actions = actions
    }
}
