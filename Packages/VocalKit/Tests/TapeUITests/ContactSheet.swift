import AppKit
import Foundation
import SwiftUI
import Testing
import TestFixtures
import VocalCore
@testable import TapeUI

@MainActor
@Suite struct ContactSheet {
    private static let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private static let renderTime = start.addingTimeInterval(10)
    private static let take = TakeID()
    private static let nextTake = TakeID()

    private static func pill(_ caption: String, _ states: [PillState], features: FixtureFeatures, through: Int = 169,
                             setupProgress: Double? = nil) -> (String, PillViewModel) {
        let vm = PillViewModel(clock: FixedClock(date: start), sleep: parkedSleep, labelHold: PillFixtures.labelHold)
        vm.setupProgress = setupProgress
        for i in 0...through {
            vm.apply(.listening(SignalFrame(level: features.level[i], bands: features.bands[i]), takeStartedAt: start, take: take))
        }
        states.forEach(vm.apply)
        return (caption, vm)
    }

    private static func caption(_ reason: JamReason) -> String {
        switch reason {
        case .micAccessOff: "microphone not allowed"
        case .typingAccessOff: "typing not allowed"
        case .modelMissing: "speech model missing"
        case .micUnavailable: "no microphone at start"
        case .micDisconnected: "mic unplugged mid-recording"
        case .transcriptionFailed: "couldn't write it out"
        case .storageFailed: "couldn't save the recording"
        }
    }

    private static let pillScale = 1.0

    private struct ScaledPill: View {
        let model: PillViewModel

        var body: some View {
            let size = PillView.size(for: model.presented)
            PillView(model: model, frozenAt: ContactSheet.renderTime, reduceMotion: false)
                .scaleEffect(ContactSheet.pillScale, anchor: .topLeading)
                .frame(width: size.width * ContactSheet.pillScale, height: size.height * ContactSheet.pillScale, alignment: .topLeading)
        }
    }

    private struct Cell<Content: View>: View {
        let caption: String
        @ViewBuilder let content: () -> Content

        var body: some View {
            VStack(alignment: .leading, spacing: 6) {
                Text(caption).font(.system(size: 11, weight: .semibold)).foregroundStyle(Brand.paper)
                content()
            }
        }
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["VOCAL_SHEET"] != nil))
    func writeSheet() throws {
        let output = try #require(ProcessInfo.processInfo.environment["VOCAL_SHEET"])
        let features = try Fixture.features()
        let last = features.level.count - 1
        let pills: [(String, PillViewModel)] = [
            ("Idle", PillViewModel(clock: FixedClock(date: Self.start), sleep: parkedSleep, labelHold: PillFixtures.labelHold)),
            Self.pill("Starting — mic not live yet", [.reading(progress: 1, take: Self.take), .landed(words: 24, typed: true),
                                                      .starting(take: Self.nextTake)], features: features),
            Self.pill("Listening", [], features: features),
            Self.pill("Switched mic mid-recording", [.notice(.switchedToBuiltInMic, frame: nil)], features: features),
            Self.pill("Writing it out", [.reading(progress: 0.5, take: Self.take)], features: features, through: last),
            Self.pill("Typed", [.reading(progress: 1, take: Self.take), .landed(words: 24, typed: true)], features: features, through: last),
            Self.pill("Copied, not typed", [.reading(progress: 1, take: Self.take), .landed(words: 24, typed: false)],
                      features: features, through: last),
            Self.pill("Nothing heard", [.reading(progress: nil, take: Self.take), .nothingHeard], features: features, through: 12),
            Self.pill("Model still downloading", [.reading(progress: nil, take: Self.take), .jam(.modelMissing)],
                      features: features, setupProgress: 0.4),
        ] + PillCopy.reasons.map { reason in
            Self.pill("Problem: " + Self.caption(reason), [.reading(progress: nil, take: Self.take), .jam(reason)], features: features)
        }
        let firstRuns: [(String, FirstRunModel)] = [
            ("First run — fresh", SettingsFixtures.firstRun(.downloading(0), mic: false, typing: false)),
            ("First run — mic allowed, 40%", SettingsFixtures.firstRun(.downloading(0.4), mic: true, typing: false)),
            ("First run — download failed", SettingsFixtures.firstRun(.stopped, mic: true, typing: true)),
            ("First run — done", SettingsFixtures.firstRun(.finished, mic: true, typing: true)),
        ]
        let columns = stride(from: 0, to: pills.count, by: 8).map { Array(pills[$0..<min($0 + 8, pills.count)]) }
        let sheet = VStack(alignment: .leading, spacing: 18) {
            Text("Vocal — rendered deck").font(.system(size: 20, weight: .bold)).foregroundStyle(Brand.paper)
            HStack(alignment: .top, spacing: 28) {
                ForEach(columns.indices, id: \.self) { column in
                    VStack(alignment: .leading, spacing: 16) {
                        ForEach(columns[column], id: \.0) { caption, vm in
                            Cell(caption: caption) { ScaledPill(model: vm) }
                        }
                    }
                }
                Cell(caption: "Settings (menu bar)") { JCardPanel(model: SettingsFixtures.panel()) }
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(firstRuns.prefix(2), id: \.0) { caption, model in
                        Cell(caption: caption) { FirstRunView(model: model) }
                    }
                }
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(firstRuns.suffix(2), id: \.0) { caption, model in
                        Cell(caption: caption) { FirstRunView(model: model) }
                    }
                }
            }
            Text("Reels, lamp and print are driven by a synthetic voice sample.")
                .font(.system(size: 10, weight: .medium)).foregroundStyle(Brand.paper.opacity(0.7))
        }
        .padding(24)
        .background(Color(hex: 0x56625D))
        .environment(\.colorScheme, .light)

        let renderer = ImageRenderer(content: sheet)
        renderer.scale = try ProcessInfo.processInfo.environment["VOCAL_SHEET_SCALE"].map {
            try #require(Double($0), "VOCAL_SHEET_SCALE must be a number")
        } ?? 2
        let image = try #require(renderer.nsImage)
        let bitmap = try #require(image.tiffRepresentation.flatMap(NSBitmapImageRep.init(data:)))
        let png = try #require(bitmap.representation(using: .png, properties: [:]))
        try png.write(to: URL(fileURLWithPath: output))
    }
}
