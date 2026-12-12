public enum InputSelection: Equatable, Sendable {
    case systemDefault
    case device(uid: String)
}
