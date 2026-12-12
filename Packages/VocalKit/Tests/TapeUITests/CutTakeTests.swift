import Foundation
import Testing
import VocalCore
@testable import TapeUI

@MainActor
@Suite struct CutTakeTests {
    private let takeA = TakeID()
    private let takeB = TakeID()

    private func readingStrip(_ vm: PillViewModel) -> TakeStrip? {
        guard case .reading(let strip, _) = vm.face(at: PillFixtures.start, reduceMotion: false).lower else { return nil }
        return strip
    }

    @Test func retriedTakeShowsNoPreviousPrint() throws {
        let vm = PillFixtures.model()
        vm.listen(.flat(0.9), times: 120, take: takeA)
        vm.apply(.reading(progress: 0.2, take: takeA))
        vm.apply(.jam(.transcriptionFailed))
        vm.apply(.reading(progress: nil, take: nil))
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).deck.leftRadius == TapeMotion.fullRadius)
        guard case .reading(let strip, _) = vm.face(at: PillFixtures.start, reduceMotion: false).lower else {
            Issue.record("reading must show the strip")
            return
        }
        #expect(strip.bins.isEmpty)
        #expect(strip.length == ReadingStrip.maxLength)
    }

    @Test func eachQueuedTakeIsReadWithItsOwnPrint() throws {
        let vm = PillFixtures.model()
        let quiet = SignalFrame.flat(0.3, bands: 0.2)
        let loud = SignalFrame.flat(0.9)
        vm.listen(quiet, times: 120, take: takeA)
        let cutA = vm.motion
        vm.pendingCount = 1
        vm.apply(.reading(progress: nil, take: takeA))
        for _ in 0..<200 { vm.apply(.listening(loud, takeStartedAt: PillFixtures.start.addingTimeInterval(3), take: takeB)) }
        let cutB = vm.motion
        vm.pendingCount = 2
        vm.apply(.reading(progress: nil, take: takeB))
        vm.apply(.reading(progress: 0.4, take: takeA))

        let stripA = try #require(readingStrip(vm))
        #expect(stripA == TakeStrip(cells: cutA.printCells, travel: cutA.travel, maxLength: ReadingStrip.maxLength))
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).deck.leftRadius == cutA.supplyRadius)

        vm.pendingCount = 1
        vm.apply(.landed(words: 4, typed: true))
        vm.apply(.reading(progress: 0.1, take: takeB))
        let stripB = try #require(readingStrip(vm))
        #expect(stripB == TakeStrip(cells: cutB.printCells, travel: cutB.travel, maxLength: ReadingStrip.maxLength))
        #expect(stripB != stripA)
        #expect(vm.face(at: PillFixtures.start, reduceMotion: false).deck.leftRadius == cutB.supplyRadius)
    }

    @Test func cutTakesAreBoundedByTheQueue() {
        let vm = PillFixtures.model()
        let takes = (0..<5).map { _ in TakeID() }
        for (k, take) in takes.enumerated() {
            for _ in 0..<30 { vm.apply(.listening(.flat(0.8), takeStartedAt: PillFixtures.start.addingTimeInterval(Double(k)), take: take)) }
            vm.apply(.reading(progress: nil, take: take))
            vm.apply(.landed(words: 1, typed: true))
        }
        vm.pendingCount = 0
        vm.apply(.reading(progress: nil, take: takes[0]))
        #expect(readingStrip(vm)?.bins.isEmpty == true)
        vm.apply(.reading(progress: nil, take: takes[4]))
        #expect(readingStrip(vm)?.bins.isEmpty == false)
    }

    @Test func progressUpdatesKeepTheCutTakesPrint() {
        let vm = PillFixtures.model()
        vm.listen(.flat(0.9), times: 120, take: takeA)
        vm.apply(.reading(progress: 0.2, take: takeA))
        let early = readingStrip(vm)
        vm.apply(.reading(progress: 0.6, take: takeA))
        #expect(readingStrip(vm)?.bins.isEmpty == false)
        #expect(readingStrip(vm) == early)
    }

    @Test func noticeMidTakeKeepsOneCutPerTake() throws {
        let vm = PillFixtures.model()
        let quiet = SignalFrame.flat(0.3, bands: 0.2)
        vm.listen(quiet, times: 120, take: takeA)
        let cutA = vm.motion
        vm.pendingCount = 1
        vm.apply(.reading(progress: nil, take: takeA))
        vm.apply(.starting(take: takeB))
        vm.listen(.flat(0.9), times: 60, take: takeB)
        vm.apply(.notice(.switchedToBuiltInMic, frame: nil))
        vm.listen(.flat(0.9), times: 60, take: takeB)
        let cutB = vm.motion
        vm.apply(.reading(progress: nil, take: takeB))
        vm.pendingCount = 2
        #expect(readingStrip(vm) == TakeStrip(cells: cutB.printCells, travel: cutB.travel, maxLength: ReadingStrip.maxLength))
        vm.apply(.reading(progress: 0.3, take: takeA))
        #expect(readingStrip(vm) == TakeStrip(cells: cutA.printCells, travel: cutA.travel, maxLength: ReadingStrip.maxLength))
    }
}
