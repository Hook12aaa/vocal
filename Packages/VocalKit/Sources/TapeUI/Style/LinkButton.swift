import SwiftUI

struct LinkButton: View {
    let title: String
    let hitMargin: EdgeInsets
    let action: () -> Void

    init(_ title: String, hitMargin: EdgeInsets = EdgeInsets(), action: @escaping () -> Void) {
        self.title = title
        self.hitMargin = hitMargin
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(TapeType.body(12).weight(.semibold))
                .underline()
                .foregroundStyle(Brand.oxide)
                .padding(hitMargin)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
