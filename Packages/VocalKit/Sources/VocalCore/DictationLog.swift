public protocol DictationLog: Sendable {
    func recent() async throws -> [Dictation]
    func delete(id: String) async throws
    func deleteAll() async throws
}
