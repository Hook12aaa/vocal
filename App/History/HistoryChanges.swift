@MainActor
final class HistoryChanges {
    private var listeners: [() -> Void] = []

    func listen(_ listener: @escaping () -> Void) {
        listeners.append(listener)
    }

    func announce() {
        for listener in listeners {
            listener()
        }
    }
}
