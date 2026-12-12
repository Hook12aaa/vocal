import Foundation
import TestFixtures
import Testing
import VocalAppCore

@Suite struct PillPlacementStoreTests {
    private let temporary: TemporaryDefaults
    private let store: PillPlacementStore

    init() throws {
        temporary = try TemporaryDefaults()
        store = PillPlacementStore(defaults: temporary.defaults)
    }

    @Test func aSavedPositionReadsBackExactly() {
        let placement = PillPlacement(bottomCentreX: 412.5, bottomCentreY: 96.25, displayUUID: "U1")

        store.remember(placement)

        #expect(store.placement() == placement)
    }

    @Test func aForgottenPositionReadsBackAsNone() {
        store.remember(PillPlacement(bottomCentreX: 412.5, bottomCentreY: 96.25, displayUUID: "U1"))

        store.forget()

        #expect(store.placement() == nil)
    }

    @Test func anUnreadableSavedPositionReadsBackAsNoneAndIsCleared() {
        temporary.defaults.set(Data("x".utf8), forKey: "pillPlacement")

        #expect(store.placement() == nil)
        #expect(temporary.defaults.object(forKey: "pillPlacement") == nil)
    }
}
