import AppKit

struct ClipboardSnapshot {
    static let concealed = NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")

    private let items: [[(type: NSPasteboard.PasteboardType, data: Data)]]

    static func asksNotToBeKept(_ pasteboard: NSPasteboard) -> Bool {
        let offRecord: Set<NSPasteboard.PasteboardType> = [concealed, PromisedDictation.transient]
        return pasteboard.pasteboardItems?.contains { !offRecord.isDisjoint(with: $0.types) } == true
    }

    static func take(_ pasteboard: NSPasteboard) -> ClipboardSnapshot? {
        guard let items = pasteboard.pasteboardItems else { return nil }
        return ClipboardSnapshot(items: items.compactMap { item in
            let readable = item.types.compactMap { type in item.data(forType: type).map { (type: type, data: $0) } }
            return readable.isEmpty ? nil : readable
        })
    }

    func restore(to pasteboard: NSPasteboard) throws {
        let restored = try items.map { types in
            let item = NSPasteboardItem()
            for (type, data) in types {
                guard item.setData(data, forType: type) else { throw TextInsertionError.clipboardNotRestored }
            }
            return item
        }
        pasteboard.clearContents()
        guard pasteboard.writeObjects(restored) else { throw TextInsertionError.clipboardNotRestored }
    }
}
