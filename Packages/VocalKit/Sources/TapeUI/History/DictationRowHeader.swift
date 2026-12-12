import SwiftUI

struct DictationRowHeader: View {
    let row: HistoryRow

    var body: some View {
        HStack(spacing: 8) {
            Text(row.time).font(TapeType.counter(10)).foregroundStyle(Brand.ink.opacity(0.7)).lineLimit(1).fixedSize()
            if let app = row.app {
                Text(app).font(TapeType.body(11).weight(.semibold)).foregroundStyle(Brand.oxide).lineLimit(1)
            }
        }
    }
}
