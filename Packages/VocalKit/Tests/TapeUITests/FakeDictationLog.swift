import Foundation
import VocalCore

actor FakeDictationLog: DictationLog {
    private(set) var entries: [Dictation] = []
    private var failNextChange = false
    private var failNextListing = false

    func keep(_ dictation: Dictation) {
        entries.append(dictation)
    }

    func removeBehindTheModelsBack(id: String) {
        entries.removeAll { $0.id == id }
    }

    func failTheNextChange() {
        failNextChange = true
    }

    func failTheNextListing() {
        failNextListing = true
    }

    func recent() throws -> [Dictation] {
        if failNextListing {
            failNextListing = false
            throw CocoaError(.fileReadNoPermission)
        }
        return entries.enumerated().sorted { ($0.element.at, $0.offset) > ($1.element.at, $1.offset) }.map(\.element)
    }

    func delete(id: String) throws {
        try failIfArmed()
        entries.removeAll { $0.id == id }
    }

    func deleteAll() throws {
        try failIfArmed()
        entries.removeAll()
    }

    private func failIfArmed() throws {
        if failNextChange {
            failNextChange = false
            throw CocoaError(.fileWriteNoPermission)
        }
    }
}
