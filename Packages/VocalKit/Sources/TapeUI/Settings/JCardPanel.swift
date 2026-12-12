import SwiftUI
import VocalCore

public struct JCardPanel: View {
    static let width = 300.0
    public static let recentShown = 3

    @ObservedObject var model: JCardPanelModel

    public init(model: JCardPanelModel) {
        self.model = model
    }

    public var body: some View {
        VStack(spacing: 0) {
            CardHeader(note: "SETTINGS")
            Rule.LeaderHatch(height: 5)
            SettingRow(icon: TapeHeadIcon(), label: "MICROPHONE") {
                MicPicker(mics: model.mics, selectedID: model.selectedMicID, select: model.actions.onSelectMic)
            }
            Rule.SpliceRule().padding(.horizontal, 14)
            SettingRow(icon: CueMarkIcon(), label: "SHORTCUT") {
                VStack(alignment: .leading, spacing: 6) {
                    model.shortcutRecorder
                    Text("Starts and stops recording, from any app.")
                        .font(TapeType.body(11.5))
                        .foregroundStyle(Brand.ink.opacity(0.7))
                }
            }
            Rule.SpliceRule().padding(.horizontal, 14)
            if let clipboardAsk {
                clipboardAsk.transition(.opacity.combined(with: .move(edge: .top)))
            }
            SettingRow(icon: ReelIcon(), label: "HISTORY") {
                VStack(alignment: .leading, spacing: 10) {
                    if model.recent.isEmpty {
                        Text(model.retention == .off
                             ? HistoryCopy.offInPanel
                             : HistoryCopy.empty)
                            .font(TapeType.body(11.5))
                            .foregroundStyle(Brand.ink.opacity(0.7))
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        ForEach(model.recent.prefix(Self.recentShown)) { row in
                            RecentRow(row: row, insert: { model.actions.onInsert(row.text) }, copy: { model.actions.onCopy(row.text) })
                        }
                    }
                    LinkButton("All history", action: model.actions.onAllHistory)
                }
            }
            CardFooter {
                Button(action: model.actions.onQuit) {
                    HStack(spacing: 7) {
                        RecStopIcon().fill(Brand.ink).frame(width: 13, height: 13)
                        Stamp("QUIT VOCAL").fixedSize()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(width: Self.width)
        .animation(.easeInOut(duration: TapeMotion.reverseDuration), value: model.clipboard)
        .tapeCard()
    }

    private var clipboardAsk: ClipboardAsk? {
        switch model.clipboard {
        case .hidden:
            nil
        case .turnOn:
            ClipboardAsk(line: "Vocal can put back what you'd copied after each paste.", action: "Turn on", act: model.actions.onTurnOnClipboard)
        case .tryAgain:
            ClipboardAsk(line: "Copy something, then click Turn on again.", action: "Turn on", act: model.actions.onTurnOnClipboard)
        case .openSettings:
            ClipboardAsk(line: "Allow Vocal in System Settings to put back what you'd copied.", action: "Open System Settings",
                         act: model.actions.onOpenClipboardSettings)
        }
    }
}

private struct SettingRow<Icon: Shape, Content: View>: View {
    let icon: Icon
    let label: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            icon.fill(Brand.ink).frame(width: 16, height: 16)
            VStack(alignment: .leading, spacing: 8) {
                Stamp(label, ink: Brand.ink.opacity(0.6)).frame(height: 16)
                content()
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }
}

private struct ClipboardAsk: View {
    let line: String
    let action: String
    let act: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            SettingRow(icon: ClipboardIcon(), label: "CLIPBOARD") {
                VStack(alignment: .leading, spacing: 3) {
                    Text(line)
                        .font(TapeType.body(11.5))
                        .foregroundStyle(Brand.ink.opacity(0.7))
                        .fixedSize(horizontal: false, vertical: true)
                    LinkButton(action, hitMargin: EdgeInsets(top: 5, leading: 0, bottom: 5, trailing: 12), action: act)
                }
            }
            Rule.SpliceRule().padding(.horizontal, 14)
        }
    }
}

private struct RecentRow: View {
    let row: HistoryRow
    let insert: () -> Void
    let copy: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                DictationRowHeader(row: row)
                Spacer(minLength: 8)
                StampButton("Insert", action: insert)
                StampButton("Copy", action: copy)
            }
            Text(row.text)
                .font(TapeType.body(12.5))
                .foregroundStyle(Brand.ink)
                .lineLimit(2)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct MicPicker: View {
    let mics: [MicChoice]
    let selectedID: String?
    let select: (String) -> Void

    var body: some View {
        Menu {
            ForEach(mics) { mic in
                Button(mic.name) { select(mic.id) }
            }
        } label: {
            HStack(spacing: 6) {
                Text(selectedName).font(TapeType.body(12.5)).foregroundStyle(Brand.ink)
                DropMark().fill(Brand.ink).frame(width: 8, height: 5)
            }
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
    }

    private static let promptWhenNoListedMicIsChosen = "Choose a microphone"

    private var selectedName: String {
        guard let mic = mics.first(where: { $0.id == selectedID }) else { return Self.promptWhenNoListedMicIsChosen }
        return mic.name
    }
}

private struct DropMark: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
