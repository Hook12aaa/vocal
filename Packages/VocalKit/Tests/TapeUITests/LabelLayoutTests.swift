import Testing
@testable import TapeUI

@MainActor
@Suite struct LabelLayoutTests {

    @Test func labelBreaksAfterTheDashOrNearTheMiddle() {
        #expect(LabelLines("Couldn't hear that — tap to try again").layouts == [
            ["Couldn't hear that — tap to try again"], ["Couldn't hear that —", "tap to try again"],
        ])
        #expect(LabelLines("Switched to MacBook mic").layouts == [
            ["Switched to MacBook mic"], ["Switched to", "MacBook mic"],
        ])
    }

    @Test func everyMessageFitsItsTapeAtEightPointsOrMore() {
        for copy in PillCopy.all {
            let layout = LabelLayout(copy)
            let size = LabelTape.fontSize(lines: layout.lines.count)
            #expect(size >= 8)
            for line in layout.lines {
                let drawn = hosted(LabelTape.stamp(line, size: size).fixedSize()).fittingSize.width
                #expect(drawn <= LabelTape.textWidth(lines: layout.lines.count), "\(copy): \(line) is \(drawn) pt")
                #expect(abs(drawn - LabelLayout.width(of: line, lines: layout.lines.count)) < 1, "\(line)")
            }
        }
        #expect(LabelLayout("24 words typed").lines == ["24 words typed"])
        #expect(LabelLayout(PillCopy.landedMessage(words: 99_999, typed: true)).lines == ["99999 words", "typed"])
        #expect(LabelLayout("Couldn't hear that — tap to try again").lines == ["Couldn't hear that —", "tap to try again"])
    }
}
