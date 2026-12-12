import Foundation
import os
import VocalCore

public struct PillPlacementStore {
    private static let key = "pillPlacement"
    private static let log = Logger.vocal(.preferences)

    private let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public func placement() -> PillPlacement? {
        guard let data = defaults.data(forKey: Self.key) else { return nil }
        do {
            return try JSONDecoder().decode(PillPlacement.self, from: data)
        } catch {
            Self.log.error("Cleared the saved pill position, which could not be read: \(String(describing: error), privacy: .public)")
            forget()
            return nil
        }
    }

    public func remember(_ placement: PillPlacement) {
        do {
            defaults.set(try JSONEncoder().encode(placement), forKey: Self.key)
        } catch {
            preconditionFailure("PillPlacement failed to encode: \(error)")
        }
    }

    public func forget() {
        defaults.removeObject(forKey: Self.key)
    }
}
