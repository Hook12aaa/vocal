import AppKit
import Foundation
import Testing
@testable import VocalSystem

private final class SlowlyFilledItem: NSPasteboardItem {
    private let promise: PromisedDictation
    private(set) var readCountedWhileFilling: [Bool] = []

    init(promise: PromisedDictation) {
        self.promise = promise
        super.init()
    }

    required init?(pasteboardPropertyList propertyList: Any, ofType type: NSPasteboard.PasteboardType) {
        nil
    }

    override func setString(_ string: String, forType type: NSPasteboard.PasteboardType) -> Bool {
        Thread.sleep(forTimeInterval: 0.02)
        readCountedWhileFilling.append(promise.wasReadAfterArmed)
        return super.setString(string, forType: type)
    }
}

@Suite(.timeLimit(.minutes(1))) struct PromisedDictationTests {
    @Test func aReadCountsOnlyOnceTheDictationHasBeenHandedOver() throws {
        let promise = PromisedDictation(text: "handed over slowly")
        let item = SlowlyFilledItem(promise: promise)
        #expect(promise.arm())

        promise.pasteboard(nil, item: item, provideDataForType: .string)

        #expect(item.readCountedWhileFilling == [false])
        #expect(promise.wasReadAfterArmed)
        #expect(item.string(forType: .string) == "handed over slowly")
    }
}
