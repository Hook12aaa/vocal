enum HeadLight: Equatable {
    case off, rec, read, error

    var layer: DeckLayerName {
        switch self {
        case .off: .head
        case .rec: .headRec
        case .read: .headRead
        case .error: .headError
        }
    }
}
