struct CutTake {
    let motion: TapeMotion
    let strip: TakeStrip

    @MainActor static let unrecorded = CutTake(motion: TapeMotion(), strip: TakeStrip(unprintedLength: ReadingStrip.maxLength))

    @MainActor init(cutting motion: TapeMotion) {
        self.init(motion: motion, strip: TakeStrip(cells: motion.printCells, travel: motion.travel, maxLength: ReadingStrip.maxLength))
    }

    private init(motion: TapeMotion, strip: TakeStrip) {
        self.motion = motion
        self.strip = strip
    }
}
