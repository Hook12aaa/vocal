import Foundation

enum HistoryEntryFile {
    static func encode(app: String?, text: String) -> Data {
        Data("\(app ?? "")\n\(text)".utf8)
    }

    static func decode(_ data: Data, name: HistoryEntryName) -> Dictation? {
        guard let content = String(data: data, encoding: .utf8),
              let newline = content.firstIndex(of: "\n") else { return nil }
        let app = String(content[..<newline])
        return Dictation(
            id: name.id,
            at: name.date,
            app: app.isEmpty ? nil : app,
            text: String(content[content.index(after: newline)...]))
    }
}
