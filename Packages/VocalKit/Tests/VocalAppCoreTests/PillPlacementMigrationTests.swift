import Foundation
import TestFixtures
import Testing
import VocalAppCore

@Suite struct PillPlacementMigrationTests {
    private let temporary: TemporaryDefaults
    private let defaults: UserDefaults
    private let store: PillPlacementStore

    init() throws {
        temporary = try TemporaryDefaults()
        defaults = temporary.defaults
        store = PillPlacementStore(defaults: defaults)
    }

    @Test func aTopAnchoredPositionFromBeforeBottomAnchoringIsCleared() {
        defaults.set(Data("{}".utf8), forKey: "pillOrigin")

        PillPlacementMigration.run(defaults: defaults, displays: [])

        #expect(defaults.object(forKey: "pillOrigin") == nil)
    }

    @Test func aSavedPositionSurvivesTheMigration() {
        let placement = PillPlacement(bottomCentreX: 1720, bottomCentreY: 81, displayUUID: "U1")
        store.remember(placement)
        defaults.set(Data("{}".utf8), forKey: "pillOrigin")

        PillPlacementMigration.run(defaults: defaults, displays: [DisplayIdentity(name: "Studio", uuid: "U1")])

        #expect(store.placement() == placement)
    }

    @Test func aPositionSavedByScreenNameMovesToThatDisplaysUUID() {
        defaults.set(Data(#"{"anchorX":10,"anchorY":20,"screenName":"Studio"}"#.utf8), forKey: "pillBottomAnchor")

        PillPlacementMigration.run(defaults: defaults, displays: [DisplayIdentity(name: "Studio", uuid: "U1")])

        #expect(store.placement() == PillPlacement(bottomCentreX: 10, bottomCentreY: 20, displayUUID: "U1"))
        #expect(defaults.object(forKey: "pillBottomAnchor") == nil)
    }

    @Test func aPositionSavedByScreenNameMovesToTheFirstDisplayWithThatName() {
        defaults.set(Data(#"{"anchorX":10,"anchorY":20,"screenName":"Studio"}"#.utf8), forKey: "pillBottomAnchor")

        PillPlacementMigration.run(defaults: defaults, displays: [
            DisplayIdentity(name: "Studio", uuid: "U1"), DisplayIdentity(name: "Studio", uuid: "U2"),
        ])

        #expect(store.placement() == PillPlacement(bottomCentreX: 10, bottomCentreY: 20, displayUUID: "U1"))
    }

    @Test func aPositionSavedByScreenNameIsDroppedWhenTheFirstDisplayWithThatNameHasNoUUID() {
        defaults.set(Data(#"{"anchorX":10,"anchorY":20,"screenName":"Studio"}"#.utf8), forKey: "pillBottomAnchor")

        PillPlacementMigration.run(defaults: defaults, displays: [
            DisplayIdentity(name: "Studio", uuid: nil), DisplayIdentity(name: "Studio", uuid: "U2"),
        ])

        #expect(store.placement() == nil)
        #expect(defaults.object(forKey: "pillBottomAnchor") == nil)
    }

    @Test func aPositionSavedForAScreenNotAttachedIsDropped() {
        defaults.set(Data(#"{"anchorX":10,"anchorY":20,"screenName":"Studio"}"#.utf8), forKey: "pillBottomAnchor")

        PillPlacementMigration.run(defaults: defaults, displays: [])

        #expect(store.placement() == nil)
        #expect(defaults.object(forKey: "pillBottomAnchor") == nil)
    }

    @Test func anUnreadablePositionSavedByScreenNameIsCleared() {
        defaults.set(Data("x".utf8), forKey: "pillBottomAnchor")

        PillPlacementMigration.run(defaults: defaults, displays: [DisplayIdentity(name: "Studio", uuid: "U1")])

        #expect(defaults.object(forKey: "pillBottomAnchor") == nil)
        #expect(store.placement() == nil)
    }

    @Test func anUnreadableSavedPositionIsCleared() {
        defaults.set(Data("x".utf8), forKey: "pillPlacement")

        PillPlacementMigration.run(defaults: defaults, displays: [])

        #expect(defaults.object(forKey: "pillPlacement") == nil)
    }
}
