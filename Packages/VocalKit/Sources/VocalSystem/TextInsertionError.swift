public enum TextInsertionError: Error, Equatable {
    case pasteboardRefusedString
    case keyEventCreationFailed
    case clipboardNotRestored
}
