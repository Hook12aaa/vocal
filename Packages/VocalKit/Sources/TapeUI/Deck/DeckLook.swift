struct DeckLook: Equatable {
    var leftRadius: Double
    var rightRadius: Double
    var leftTurn: Double
    var rightTurn: Double
    var leftBlur: Double
    var rightBlur: Double
    var print: [PrintMark]
    var takeUpOnRight: Bool
    var lamp: Double
    var head: HeadLight
    var tape: TapeRun
    var queued: Int
}

extension DeckLook {
    init(motion: TapeMotion, drive: ReelDrive, head: HeadLight, lamp: Double, tape: TapeRun, queued: Int) {
        let supplyTurn = drive.turns ? motion.supplyAngle : 0, takeTurn = drive.turns ? motion.takeAngle : 0
        let supplyBlur = drive.blurs ? motion.supplySpin * TapeMotion.shutter : 0
        let takeBlur = drive.blurs ? motion.takeSpin * TapeMotion.shutter : 0
        let print = PrintWindow.marks(for: motion, drive: drive)
        switch motion.side {
        case .a:
            self.init(leftRadius: motion.supplyRadius, rightRadius: motion.takeRadius, leftTurn: -supplyTurn, rightTurn: -takeTurn,
                      leftBlur: -supplyBlur, rightBlur: -takeBlur, print: print, takeUpOnRight: true,
                      lamp: lamp, head: head, tape: tape, queued: queued)
        case .b:
            self.init(leftRadius: motion.takeRadius, rightRadius: motion.supplyRadius, leftTurn: takeTurn, rightTurn: supplyTurn,
                      leftBlur: takeBlur, rightBlur: supplyBlur, print: print, takeUpOnRight: false,
                      lamp: lamp, head: head, tape: tape, queued: queued)
        }
    }
}
