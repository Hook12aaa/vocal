import Foundation
import os
import VocalCore

public enum PillPlacementMigration {
    private enum Key {
        static let placementByScreenName = "pillBottomAnchor"
        static let topAnchoredPlacementFromBeforeBottomAnchoring = "pillOrigin"
    }

    private static let log = Logger.vocal(.preferences)

    public static func run(defaults: UserDefaults, displays: [DisplayIdentity]) {
        let store = PillPlacementStore(defaults: defaults)
        clearTopAnchoredPlacement(in: defaults)
        movePlacementSavedByScreenName(in: defaults, to: store, displays: displays)
        clearUnreadablePlacement(in: store)
    }

    private static func clearTopAnchoredPlacement(in defaults: UserDefaults) {
        guard defaults.object(forKey: Key.topAnchoredPlacementFromBeforeBottomAnchoring) != nil else { return }
        log.notice("Cleared a pill position saved by an older build, which measured from the pill's top")
        defaults.removeObject(forKey: Key.topAnchoredPlacementFromBeforeBottomAnchoring)
    }

    private static func movePlacementSavedByScreenName(in defaults: UserDefaults, to store: PillPlacementStore,
                                                       displays: [DisplayIdentity]) {
        guard let byName = takePlacementByScreenName(from: defaults) else { return }
        guard let display = displays.first(where: { $0.name == byName.screenName }), let uuid = display.uuid else {
            log.notice("Dropped a saved pill position for a screen that is not attached now")
            return
        }
        store.remember(PillPlacement(bottomCentreX: byName.bottomCentreX, bottomCentreY: byName.bottomCentreY, displayUUID: uuid))
    }

    private static func takePlacementByScreenName(from defaults: UserDefaults) -> PillPlacementByScreenName? {
        guard let data = defaults.data(forKey: Key.placementByScreenName) else { return nil }
        defaults.removeObject(forKey: Key.placementByScreenName)
        do {
            return try JSONDecoder().decode(PillPlacementByScreenName.self, from: data)
        } catch {
            log.error("Cleared an older saved pill position, which could not be read: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    private static func clearUnreadablePlacement(in store: PillPlacementStore) {
        _ = store.placement()
    }
}

fileprivate struct PillPlacementByScreenName: Decodable {
    let bottomCentreX: Double
    let bottomCentreY: Double
    let screenName: String

    private enum CodingKeys: String, CodingKey {
        case bottomCentreX = "anchorX"
        case bottomCentreY = "anchorY"
        case screenName
    }
}
