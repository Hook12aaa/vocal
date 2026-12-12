import CoreGraphics
import Foundation
import PDFKit
import SwiftUI
import Testing
import VocalCore
@testable import TapeUI

@MainActor
func visibleText<V: View>(_ view: V) throws -> String {
    let renderer = ImageRenderer(content: view.environment(\.colorScheme, .light))
    let data = NSMutableData()
    renderer.render { size, draw in
        var box = CGRect(origin: .zero, size: size)
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let pdf = CGContext(consumer: consumer, mediaBox: &box, nil) else {
            preconditionFailure("could not open a PDF context")
        }
        pdf.beginPDFPage(nil)
        draw(pdf)
        pdf.endPDFPage()
        pdf.closePDF()
    }
    return try #require(PDFDocument(data: data as Data)?.string)
}

enum Jargon {
    static let words = ["JAM", "SIDE A", "A1", "A2", "A3", "A4", "B1", "B2", "CUE", "TAKE", "MODE"]
    static func found(in text: String) throws -> [String] {
        let wordPattern = try Regex("(?i)\\b(JAM|SIDE\\s+A|A[1-4]|B[12]|CUE|TAKE|MODE)\\b")
        let trackedCapsSplitIntoGlyphs = try Regex("(?:\\b\\S{1,2} ){2,}\\S{1,2}\\b")
        var hits = text.matches(of: wordPattern).map { String(text[$0.range]) }
        for run in text.matches(of: trackedCapsSplitIntoGlyphs) {
            let joined = text[run.range].replacingOccurrences(of: " ", with: "").uppercased()
            hits += words.map { $0.replacingOccurrences(of: " ", with: "") }.filter { joined.contains($0) }
        }
        return hits
    }
}

@MainActor
@Suite(.serialized) struct VisibleTextTests {
    private static let take = TakeID()

    private static func squeezed(_ text: String) -> String {
        text.filter { !$0.isWhitespace }
    }

    @Test func scanCatchesJargonInTrackedCapsAndInSentences() throws {
        let tracked = try visibleText(Stamp("SIDE A · CUE"))
        #expect(Set(try Jargon.found(in: tracked)) == ["SIDEA", "CUE"])
        let label = try visibleText(LabelTape(layout: LabelLayout("Mic jam — retry take")))
        #expect(Set(try Jargon.found(in: label).map { $0.uppercased() }) == ["JAM", "TAKE"])
        #expect(try Jargon.found(in: "Choose a model").isEmpty)
    }

    private static var everyPillState: [(name: String, model: PillViewModel)] {
        let frame = SignalFrame.flat(0.6)
        func model(_ states: [PillState], setupProgress: Double? = nil) -> PillViewModel {
            let vm = PillFixtures.model()
            vm.setupProgress = setupProgress
            vm.pendingCount = 1
            states.forEach(vm.apply)
            return vm
        }
        let listening = PillState.listening(frame, takeStartedAt: PillFixtures.start, take: take)
        var all: [(String, PillViewModel)] = [
            ("idle", model([.idle])),
            ("starting", model([.starting(take: take)])),
            ("listening", model([.starting(take: take), listening])),
            ("notice", model([listening, .notice(.switchedToBuiltInMic, frame: nil)])),
            ("reading", model([listening, .reading(progress: 0.5, take: take)])),
            ("readingSweep", model([listening, .reading(progress: nil, take: take)])),
            ("landedTyped", model([listening, .reading(progress: 1, take: take), .landed(words: 24, typed: true)])),
            ("landedOne", model([listening, .reading(progress: 1, take: take), .landed(words: 1, typed: true)])),
            ("landedNotTyped", model([listening, .reading(progress: 1, take: take), .landed(words: 24, typed: false)])),
            ("nothingHeard", model([listening, .reading(progress: nil, take: take), .nothingHeard])),
            ("gettingReady", model([.jam(.modelMissing)], setupProgress: 0.4)),
        ]
        all += PillCopy.reasons.map { ("\($0)", model([.jam($0)])) }
        return all
    }

    @Test func noJargonOnThePill() throws {
        for (name, vm) in Self.everyPillState {
            let face = vm.face(at: PillFixtures.start.addingTimeInterval(10), reduceMotion: false)
            var text = try visibleText(PillView(model: vm, frozenAt: PillFixtures.start.addingTimeInterval(10), reduceMotion: false))
            if case .label(let layout) = face.lower {
                #expect(Self.squeezed(text).contains(Self.squeezed(layout.lines.joined())), "\(name) label not found on screen: \(text)")
                text += "\n" + LabelLines(layout.lines.joined(separator: " ")).layouts.flatMap { $0 }.joined(separator: "\n")
            }
            #expect(try Jargon.found(in: text).isEmpty, "\(name): \(text)")
        }
    }

    @Test func noCounterOnThePill() throws {
        for (name, vm) in Self.everyPillState {
            let face = vm.face(at: PillFixtures.start.addingTimeInterval(10), reduceMotion: false)
            let text = try visibleText(PillView(model: vm, frozenAt: PillFixtures.start.addingTimeInterval(10), reduceMotion: false))
            guard case .label(let layout) = face.lower else {
                #expect(Self.squeezed(text).isEmpty, "\(name) shows text without a message: \(text)")
                continue
            }
            #expect(Self.squeezed(text) == Self.squeezed(layout.lines.joined()), "\(name): \(text)")
        }
        for name in ["starting", "listening", "reading", "readingSweep"] {
            let vm = try #require(Self.everyPillState.first { $0.name == name }?.model)
            let text = try visibleText(PillView(model: vm, frozenAt: PillFixtures.start.addingTimeInterval(10), reduceMotion: false))
            #expect(!text.contains { $0.isNumber }, "\(name): \(text)")
        }
    }

    @Test func noJargonInSettings() throws {
        for (name, model) in SettingsFixtures.allPanels {
            let text = try visibleText(JCardPanel(model: model))
            #expect(Self.squeezed(text).lowercased().contains("microphone"), "\(name): \(text)")
            #expect(try Jargon.found(in: text).isEmpty, "\(name): \(text)")
        }
    }

    @Test func noJargonInFirstRun() throws {
        for (name, model) in SettingsFixtures.allFirstRuns {
            let text = try visibleText(FirstRunView(model: model))
            #expect(!text.isEmpty, "\(name)")
            #expect(try Jargon.found(in: text).isEmpty, "\(name): \(text)")
        }
    }

    @Test func firstRunSaysHowToClearAStaleTypingEntry() throws {
        let blocked = try visibleText(FirstRunView(model: SettingsFixtures.firstRun(
            .finished, mic: true, typing: false, typingStillBlocked: true)))
        #expect(Self.squeezed(blocked).contains(Self.squeezed(FirstRunView.typingRecovery)), "\(blocked)")
        let fresh = try visibleText(FirstRunView(model: SettingsFixtures.firstRun(.finished, mic: true, typing: false)))
        #expect(!Self.squeezed(fresh).contains("Stillnotworking"), "\(fresh)")
    }

    @Test func readyScreenPointsAtTheDeck() throws {
        let ready = try visibleText(FirstRunView(model: SettingsFixtures.firstRun(.finished, mic: true, typing: true)))
        #expect(Self.squeezed(ready).contains(Self.squeezed(FirstRunView.readyHint)), "\(ready)")
        #expect(FirstRunView.readyHint == "Click the tape deck at the bottom of your screen, or press ⌥ Space.")
    }

    @Test func spokenLabelsAreThePillsMessagesInPlainWords() throws {
        for (name, vm) in Self.everyPillState {
            let label = vm.accessibilityLabel
            #expect(!label.isEmpty, "\(name)")
            #expect(try Jargon.found(in: label).isEmpty, "\(name): \(label)")
            let face = vm.face(at: PillFixtures.start.addingTimeInterval(10), reduceMotion: false)
            if case .label(let layout) = face.lower {
                #expect(Self.squeezed(label).contains(Self.squeezed(layout.lines.joined(separator: " "))), "\(name): \(label)")
            }
        }
        let idle = try #require(Self.everyPillState.first { $0.name == "idle" }?.model)
        #expect(idle.accessibilityLabel == "Vocal — click to start dictating")
        let listening = try #require(Self.everyPillState.first { $0.name == "listening" }?.model)
        #expect(listening.accessibilityLabel == "Recording — click to stop")
        #expect(try Jargon.found(in: CassetteGlyph.accessibilityLabel).isEmpty)
        #expect(CassetteGlyph.accessibilityLabel == "Vocal")
    }
}
