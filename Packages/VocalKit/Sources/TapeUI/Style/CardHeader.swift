import SwiftUI

struct CardHeader: View {
    let note: String

    var body: some View {
        HStack(spacing: 10) {
            CassetteGlyph().fill(Brand.paper).frame(width: 18, height: 18)
            Text("VOCAL").font(TapeType.stamp(15)).tracking(2).foregroundStyle(Brand.paper)
            Spacer(minLength: 8)
            Text(note).font(TapeType.counter(9.5)).foregroundStyle(Brand.paper.opacity(0.8))
        }
        .padding(.horizontal, 14)
        .frame(height: 40)
        .background(Brand.ink)
    }
}
