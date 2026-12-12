import SwiftUI

struct StampButton: View {
    let title: String
    let action: () -> Void

    init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Stamp(title).fixedSize().contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
