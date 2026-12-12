import Foundation

public protocol Recorder: Sendable {
    func start(writingTo url: URL, onFrame: @escaping @Sendable (SignalFrame) -> Void,
               onInterruption: @escaping @Sendable (RecorderInterruption) -> Void) async throws
    func stop() async throws
}

public protocol Transcriber: Sendable {
    func transcribe(fileURL: URL, progress: @escaping @Sendable (Double?) -> Void) async throws -> String
}

public protocol FocusTracker: Sendable {
    func frontmost() -> FocusTarget?
}

public protocol TextInserter: Sendable {
    @MainActor func copy(_ text: String) throws
    @MainActor func type(_ text: String) async throws -> PasteOutcome
}

public protocol SecureInputProbe: Sendable {
    func isActive() -> Bool
}

public protocol PermissionChecking: Sendable {
    var micGranted: Bool { get }
    var typingGranted: Bool { get }
}

@MainActor
public protocol ModelReadiness {
    var modelInstalled: Bool { get }
}

public protocol DateProviding: Sendable {
    func now() -> Date
}
