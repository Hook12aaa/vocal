@MainActor
final class LabelLayoutCache {
    private var measured: [String: LabelLayout] = [:]

    func layout(_ message: String) -> LabelLayout {
        if let known = measured[message] { return known }
        let layout = LabelLayout(message)
        measured[message] = layout
        return layout
    }
}
