import AppKit
import SnapshotTesting
import SwiftUI
import VocalCore
@testable import TapeUI

private final class RetinaWindow: NSWindow {
    override var backingScaleFactor: CGFloat { 2 }
}

struct Bench<Content: View>: View {
    let sampleData: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 6) {
            content()
            if sampleData {
                Text("SAMPLE DATA · synthetic voice")
                    .font(.system(size: 7, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Brand.paper)
            }
        }
        .padding(10)
        .background(Color(hex: 0x56625D))
    }
}

@MainActor
func hosted<V: View>(_ view: V) -> NSView {
    let host = NSHostingView(rootView: view.environment(\.colorScheme, .light))
    host.appearance = NSAppearance(named: .aqua)
    host.frame = CGRect(origin: .zero, size: host.fittingSize)
    let window = RetinaWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
    window.appearance = NSAppearance(named: .aqua)
    window.contentView = host
    host.layoutSubtreeIfNeeded()
    return host
}

@MainActor
private func sRGBImage(of view: NSView) -> NSImage {
    guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
        preconditionFailure("the view gave no bitmap to cache its display in")
    }
    view.cacheDisplay(in: view.bounds, to: rep)
    guard let pinned = rep.converting(to: .sRGB, renderingIntent: .default) else {
        preconditionFailure("the cached display did not convert to sRGB")
    }
    let image = NSImage(size: view.bounds.size)
    image.addRepresentation(pinned)
    return image
}

@MainActor let snapshotImage = Snapshotting<NSImage, NSImage>
    .image(precision: 0.99, perceptualPrecision: 0.98)
    .pullback { (view: NSView) in MainActor.assumeIsolated { sRGBImage(of: view) } }
