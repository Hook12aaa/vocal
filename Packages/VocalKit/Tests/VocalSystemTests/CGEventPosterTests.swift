import Carbon.HIToolbox
import CoreGraphics
import Testing
@testable import VocalSystem

struct CGEventPosterTests {
    @Test(arguments: [true, false])
    func commandVCarriesOnlyCommandAndIgnoresHeldModifiers(keyDown: Bool) throws {
        let event = try CGEventPoster().event(keyCode: CGKeyCode(kVK_ANSI_V), keyDown: keyDown, flags: .maskCommand)
        #expect(event.flags == .maskCommand)
        let sourceState = event.getIntegerValueField(.eventSourceStateID)
        #expect(sourceState != Int64(CGEventSourceStateID.combinedSessionState.rawValue))
        #expect(sourceState != Int64(CGEventSourceStateID.hidSystemState.rawValue))
    }
}
