enum ReadHead: Equatable {
    case determinate(Double)
    case sweep(Double)

    var position: Double {
        switch self {
        case .determinate(let progress), .sweep(let progress): progress
        }
    }
}
