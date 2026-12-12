import SwiftUI

struct PillFaceView: View {
    let face: PillFace
    let reduceMotion: Bool

    private struct ReelIdentity: Hashable {
        let reversals: Int
    }

    private struct ReelAndSizeIdentity: Hashable {
        let reversals: Int
        let isIdle: Bool
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            switch face.lower {
            case .none:
                EmptyView()
            case .reading(let strip, let head):
                ReadingStrip(strip: strip, head: head)
            case .label(let layout):
                LabelTape(layout: layout)
            }
            deck
        }
        .frame(width: size.width, height: size.height, alignment: .bottom)
    }

    private var size: CGSize {
        if face.isIdle { return PillFrame.idle }
        return face.lower == .none ? PillFrame.deck.size : PillFrame.labelled.size
    }

    @ViewBuilder private var deck: some View {
        let scale = face.isIdle ? DeckGeometry.idleScale : 1
        let fade = AnyTransition.opacity.animation(.easeInOut(duration: TapeMotion.reverseDuration))
        if reduceMotion {
            DeckCanvas(look: face.deck)
                .scaleEffect(scale, anchor: DeckGeometry.scaleAnchor)
                .id(ReelAndSizeIdentity(reversals: face.reversals, isIdle: face.isIdle))
                .transition(fade)
        } else {
            DeckCanvas(look: face.deck)
                .animation(PillView.grow) { $0.scaleEffect(scale, anchor: DeckGeometry.scaleAnchor) }
                .id(ReelIdentity(reversals: face.reversals))
                .transition(fade)
        }
    }
}
