import Foundation

public enum TakeStoreError: Error, Equatable {
    case notTheFailedTake(URL)
    case unrecognisedTake(URL)
    case noModificationDate(URL)
}
