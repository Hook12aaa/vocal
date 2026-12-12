import SwiftUI

@MainActor
public final class FirstRunModel: ObservableObject {
    @Published public var download: SetupDownload {
        didSet {
            if case .downloading(let fraction) = download {
                precondition((0...1).contains(fraction), "download fraction out of range: \(fraction)")
            }
        }
    }
    @Published public var micGranted: Bool
    @Published public var typingGranted: Bool
    @Published public var typingStillBlocked = false
    public let actions: FirstRunActions

    public init(download: SetupDownload, micGranted: Bool, typingGranted: Bool, actions: FirstRunActions) {
        self.download = download
        self.micGranted = micGranted
        self.typingGranted = typingGranted
        self.actions = actions
    }

    public var isReady: Bool {
        download == .finished && micGranted && typingGranted
    }
}
