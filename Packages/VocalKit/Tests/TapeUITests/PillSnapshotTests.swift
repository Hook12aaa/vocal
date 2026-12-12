import Foundation
import SnapshotTesting
import SwiftUI
import Testing
import TestFixtures
import VocalCore
@testable import TapeUI

@MainActor
@Suite(.serialized) struct PillSnapshotTests {
    static let takeStart = Date(timeIntervalSinceReferenceDate: 800_000_000)
    static let renderTime = takeStart.addingTimeInterval(10)
    static let take = TakeID(UUID(uuidString: "00000000-0000-0000-0000-00000000000A")!)

    private func model() -> PillViewModel {
        PillViewModel(clock: FixedClock(date: Self.takeStart), sleep: parkedSleep, labelHold: PillFixtures.labelHold)
    }

    private func fixtureFrame(_ features: FixtureFeatures, _ index: Int) -> SignalFrame {
        SignalFrame(level: features.level[index], bands: features.bands[index])
    }

    private func listened(through last: Int) throws -> PillViewModel {
        let features = try Fixture.features()
        let vm = model()
        for i in 0...last {
            vm.apply(.listening(fixtureFrame(features, i), takeStartedAt: Self.takeStart, take: Self.take))
        }
        return vm
    }

    private func cutAfterFixture(_ next: PillState) throws -> PillViewModel {
        let vm = try listened(through: Fixture.features().level.count - 1)
        vm.apply(.reading(progress: 0, take: Self.take))
        vm.apply(next)
        return vm
    }

    private func check(_ vm: PillViewModel, sampleData: Bool, fileID: StaticString = #fileID, file: StaticString = #filePath,
                       testName: String = #function, line: UInt = #line, column: UInt = #column) {
        let view = Bench(sampleData: sampleData) { PillView(model: vm, frozenAt: Self.renderTime, reduceMotion: false) }
        assertSnapshot(of: hosted(view), as: snapshotImage, fileID: fileID, file: file, testName: testName, line: line, column: column)
    }

    @Test func idle() {
        check(model(), sampleData: false)
    }

    @Test func listeningEarly() throws {
        check(try listened(through: 66), sampleData: true)
    }

    @Test func listeningPeak() throws {
        check(try listened(through: 169), sampleData: true)
    }

    @Test func listeningLate() throws {
        check(try listened(through: 420), sampleData: true)
    }

    @Test func listeningSideB() throws {
        let features = try Fixture.features()
        let vm = model()
        for i in 0..<(12 * 60) {
            vm.apply(.listening(SignalFrame(level: 1, bands: features.bands[i % features.bands.count]), takeStartedAt: Self.takeStart, take: Self.take))
        }
        #expect(vm.motion.side == .b)
        #expect(!vm.motion.isReversing)
        check(vm, sampleData: true)
    }

    @Test func starting() throws {
        let vm = try cutAfterFixture(.landed(words: 24, typed: true))
        vm.apply(.starting(take: TakeID(UUID(uuidString: "00000000-0000-0000-0000-00000000000B")!)))
        check(vm, sampleData: false)
    }

    @Test func noticeSwitchedMic() throws {
        let vm = try listened(through: 169)
        vm.apply(.notice(.switchedToBuiltInMic, frame: nil))
        check(vm, sampleData: true)
    }

    @Test func readingDeterminate50() throws {
        check(try cutAfterFixture(.reading(progress: 0.5, take: Self.take)), sampleData: true)
    }

    @Test func readingIndeterminate() throws {
        check(try cutAfterFixture(.reading(progress: nil, take: Self.take)), sampleData: true)
    }

    @Test func readingRetryNoPrint() throws {
        let vm = try cutAfterFixture(.jam(.transcriptionFailed))
        vm.apply(.reading(progress: 0.5, take: nil))
        check(vm, sampleData: false)
    }

    @Test func landedTyped24() throws {
        check(try cutAfterFixture(.landed(words: 24, typed: true)), sampleData: true)
    }

    @Test func landedNotTyped24() throws {
        check(try cutAfterFixture(.landed(words: 24, typed: false)), sampleData: true)
    }

    @Test func missed24() throws {
        check(try cutAfterFixture(.missed(words: 24)), sampleData: true)
    }

    @Test func nothingHeard() {
        let vm = model()
        let silence = SignalFrame(level: 0, bands: Array(repeating: 0, count: SignalFrame.bandCount))
        for _ in 0..<12 { vm.apply(.listening(silence, takeStartedAt: Self.takeStart, take: Self.take)) }
        vm.apply(.reading(progress: nil, take: Self.take))
        vm.apply(.nothingHeard)
        check(vm, sampleData: false)
    }

    private func jammed(_ reason: JamReason) -> PillViewModel {
        let vm = model()
        vm.apply(.jam(reason))
        return vm
    }

    @Test func jamMicAccessOff() { check(jammed(.micAccessOff), sampleData: false) }
    @Test func jamTypingAccessOff() { check(jammed(.typingAccessOff), sampleData: false) }
    @Test func jamModelMissing() { check(jammed(.modelMissing), sampleData: false) }
    @Test func jamMicUnavailable() { check(jammed(.micUnavailable), sampleData: false) }
    @Test func jamMicDisconnected() { check(jammed(.micDisconnected), sampleData: false) }
    @Test func jamTranscriptionFailed() { check(jammed(.transcriptionFailed), sampleData: false) }
    @Test func jamStorageFailed() { check(jammed(.storageFailed), sampleData: false) }

    @Test func gettingReady40() {
        let vm = jammed(.modelMissing)
        vm.setupProgress = 0.4
        check(vm, sampleData: false)
    }

    @Test func queueMarkTwoPending() throws {
        let vm = try listened(through: 169)
        vm.pendingCount = 2
        check(vm, sampleData: true)
    }
}
