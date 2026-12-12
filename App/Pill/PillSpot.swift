import AppKit
import os
import TapeUI
import VocalAppCore
import VocalCore

@MainActor
struct PillSpot {
    private static let log = Logger.vocal(.preferences)

    private let placementStore: PillPlacementStore

    init(preferences: Preferences) {
        placementStore = preferences.placementStore
    }

    func bottomCentre() -> NSPoint {
        rememberedBottomCentreClampedToItsAttachedDisplay() ?? PillAnchor.default(in: Self.menuBarScreen().visibleFrame)
    }

    func remember(_ bottomCentre: NSPoint, on screen: NSScreen) {
        guard let id = screen.displayUUID else {
            Self.log.error("The pill was moved to a display without a UUID, so its spot is not remembered")
            return
        }
        placementStore.remember(PillPlacement(bottomCentreX: bottomCentre.x, bottomCentreY: bottomCentre.y, displayUUID: id))
    }

    private func rememberedBottomCentreClampedToItsAttachedDisplay() -> NSPoint? {
        guard let placement = placementStore.placement(),
              let screen = NSScreen.screens.first(where: { $0.displayUUID == placement.displayUUID }) else { return nil }
        return PillAnchor.clamped(NSPoint(x: placement.bottomCentreX, y: placement.bottomCentreY), in: screen.visibleFrame)
    }

    private static func menuBarScreen() -> NSScreen {
        guard let screen = NSScreen.screens.first else { preconditionFailure("no screen to put the pill on") }
        return screen
    }
}
