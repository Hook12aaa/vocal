struct PillFace: Equatable {
    enum Lower: Equatable {
        case none
        case reading(TakeStrip, ReadHead)
        case label(LabelLayout)
    }

    let isIdle: Bool
    let deck: DeckLook
    let lower: Lower
    let reversals: Int
}
