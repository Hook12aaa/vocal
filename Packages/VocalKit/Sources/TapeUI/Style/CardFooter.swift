import SwiftUI

struct CardFooter<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            Rule.FoldLine()
            HStack {
                Spacer(minLength: 0)
                content()
            }
            .frame(height: 36)
            .padding(.horizontal, 14)
            .background(Brand.hub)
        }
    }
}
