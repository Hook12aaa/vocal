import SwiftUI

struct Stamp: View {
    let copy: String
    let size: CGFloat
    let ink: Color

    init(_ copy: String, size: CGFloat = 9, ink: Color = Brand.ink) {
        self.copy = copy
        self.size = size
        self.ink = ink
    }

    var body: some View {
        Text(copy).font(TapeType.stamp(size)).tracking(size * 0.13).foregroundStyle(ink).lineLimit(1)
    }
}
