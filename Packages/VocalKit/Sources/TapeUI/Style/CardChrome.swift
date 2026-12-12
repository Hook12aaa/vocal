import SwiftUI

extension View {
    func tapeCard() -> some View {
        background(Brand.paper)
            .clipShape(RoundedRectangle(cornerRadius: 7))
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(Brand.ink.opacity(0.35), lineWidth: 0.75))
    }
}
