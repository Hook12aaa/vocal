import Foundation
import VocalAppCore

@MainActor
struct Preferences {
    private enum Key {
        static let selectedInputUID = "selectedInputUID"
    }

    let defaults: UserDefaults

    var placementStore: PillPlacementStore {
        PillPlacementStore(defaults: defaults)
    }

    var retentionSetting: RetentionSetting {
        RetentionSetting(defaults: defaults)
    }

    var selectedInputUID: String? {
        get { defaults.string(forKey: Key.selectedInputUID) }
        nonmutating set { defaults.set(newValue, forKey: Key.selectedInputUID) }
    }
}
