import SwiftUI
import VocalCore

public struct HistoryView: View {
    @ObservedObject var model: HistoryModel

    public init(model: HistoryModel) {
        self.model = model
    }

    public var body: some View {
        VStack(spacing: 0) {
            CardHeader(note: "HISTORY")
            Rule.LeaderHatch(height: 5)
            if model.changeFailed {
                Text("Couldn't delete — try again")
                    .font(TapeType.body(11.5).weight(.semibold))
                    .foregroundStyle(Signal.jam)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.top, 10)
            }
            VStack(alignment: .leading, spacing: 8) {
                Stamp("Keep dictations for", ink: Brand.ink.opacity(0.6)).frame(height: 16)
                RetentionPicker(selected: model.retention) { retention in
                    Task { await model.choose(retention) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            Rule.SpliceRule().padding(.horizontal, 14)
            if model.rows.isEmpty {
                Text(model.retention == .off ? HistoryCopy.off : HistoryCopy.empty)
                    .font(TapeType.body(12.5))
                    .foregroundStyle(Brand.ink.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(14)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(model.rows) { row in
                            EntryRow(row: row, copy: { model.copy(row) }, delete: { Task { await model.delete(row) } })
                            if row.id != model.rows.last?.id {
                                Rectangle().fill(Brand.ink.opacity(0.18)).frame(height: 0.75).padding(.horizontal, 14)
                            }
                        }
                    }
                }
                CardFooter {
                    StampButton("Delete all") { Task { await model.deleteAll() } }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Brand.paper)
    }
}

private struct EntryRow: View {
    let row: HistoryRow
    let copy: () -> Void
    let delete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                DictationRowHeader(row: row)
                Spacer(minLength: 8)
                StampButton("Copy", action: copy)
                Button(action: delete) {
                    Text("✕").font(TapeType.body(12).weight(.bold)).foregroundStyle(Brand.ink).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Delete")
            }
            Text(row.text)
                .font(TapeType.body(12.5))
                .foregroundStyle(Brand.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}

private struct RetentionPicker: View {
    let selected: Retention
    let choose: (Retention) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Retention.allCases, id: \.self) { retention in
                let isSelected = retention == selected
                Button {
                    choose(retention)
                } label: {
                    Text(Self.label(retention))
                        .font(TapeType.body(12).weight(.semibold))
                        .foregroundStyle(isSelected ? Brand.paper : Brand.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 26)
                        .background(isSelected ? Brand.ink : Color.clear)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                if retention != Retention.allCases.last {
                    Rectangle().fill(Brand.ink).frame(width: 1, height: 26)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 3))
        .overlay(RoundedRectangle(cornerRadius: 3).stroke(Brand.ink, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Keep dictations for")
    }

    private static func label(_ retention: Retention) -> String {
        switch retention {
        case .off: "Off"
        case .oneHour: "1 hour"
        case .oneDay: "24 hours"
        case .oneWeek: "7 days"
        }
    }
}
