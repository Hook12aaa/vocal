import SwiftUI
import VocalCore

public struct PillView: View {
    public static func size(for state: PillState) -> CGSize {
        switch state {
        case .idle:
            PillFrame.idle
        case .starting, .listening:
            PillFrame.deck.size
        case .reading, .notice, .landed, .missed, .nothingHeard, .jam:
            PillFrame.labelled.size
        }
    }

    public static let largestSize = PillFrame.labelled.size

    public static let deckBottomInset = PillFrame.deck.maxY - DeckGeometry.body.maxY

    public static let shrinkDelay = 0.4

    static let grow = Animation.spring(duration: shrinkDelay, bounce: 0.2)

    @ObservedObject private var model: PillViewModel
    private let onTap: () -> Void
    private let still: PillStill?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(model: PillViewModel, onTap: @escaping () -> Void) {
        self.model = model
        self.onTap = onTap
        still = nil
    }

    init(model: PillViewModel, frozenAt date: Date, reduceMotion: Bool) {
        self.model = model
        onTap = {}
        still = PillStill(date: date, reduceMotion: reduceMotion)
    }

    public var body: some View {
        Group {
            if let still {
                PillFaceView(face: model.face(at: still.date, reduceMotion: still.reduceMotion), reduceMotion: still.reduceMotion)
            } else {
                TimelineView(.animation(paused: !model.isTimeDriven)) { timeline in
                    PillFaceView(face: model.face(at: timeline.date, reduceMotion: reduceMotion), reduceMotion: reduceMotion)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.accessibilityLabel)
        .accessibilityAddTraits(.isButton)
    }

    public func pinnedToWindowBottom() -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }
}
