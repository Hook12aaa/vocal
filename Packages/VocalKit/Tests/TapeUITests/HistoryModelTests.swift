import Foundation
import Testing
import VocalCore
@testable import TapeUI

@MainActor
@Suite struct HistoryModelTests {
    @Test func refreshAfterAnEntryIsDeletedUnderneathDropsItsRow() async throws {
        let bench = HistoryBench(retention: .oneWeek)
        await bench.keepThree()
        let model = bench.model()
        await model.refresh()
        #expect(model.rows.count == 3)
        let oldest = try #require(model.rows.last)
        await bench.dictations.removeBehindTheModelsBack(id: oldest.id)
        await model.refresh()
        #expect(model.rows.map(\.text) == ["Ship it 🚀 today", "no app was in front for this one"])
    }

    @Test func aDictationThatLandsWhileOpenAppearsOnRefresh() async throws {
        let bench = HistoryBench(retention: .oneDay)
        let model = bench.model()
        await model.refresh()
        #expect(model.rows.isEmpty)
        await bench.keep("just now", app: nil)
        await model.refresh()
        #expect(model.rows.map(\.text) == ["just now"])
    }

    @Test func aLoneEntryRemovedWhileOpenLeavesNoRows() async throws {
        let bench = HistoryBench(retention: .oneDay)
        await bench.keep("soon gone", app: nil)
        let model = bench.model()
        await model.refresh()
        #expect(model.rows.count == 1)
        let entry = try #require(model.rows.first)
        await bench.dictations.removeBehindTheModelsBack(id: entry.id)
        await model.refresh()
        #expect(model.rows.isEmpty)
    }

    @Test func deletingARowThatExpiredUnderneathIsNotAFailure() async throws {
        let bench = HistoryBench(retention: .oneWeek)
        await bench.keepThree()
        let model = bench.model()
        await model.refresh()
        let row = model.rows[0]
        try await bench.dictations.delete(id: row.id)
        await model.delete(row)
        #expect(!model.changeFailed)
        #expect(model.rows.count == 2)
    }

    @Test func aDeleteThatFailsSaysSoAndKeepsTheRow() async throws {
        let bench = HistoryBench(retention: .oneWeek)
        await bench.keepThree()
        let model = bench.model()
        await model.refresh()
        await bench.dictations.failTheNextChange()
        await model.delete(model.rows[0])
        #expect(model.changeFailed)
        #expect(model.rows.count == 3)
        await bench.dictations.failTheNextChange()
        await model.deleteAll()
        #expect(model.changeFailed)
        #expect(model.rows.count == 3)
        await model.deleteAll()
        #expect(!model.changeFailed)
        #expect(model.rows.isEmpty)
        #expect(await bench.dictations.entries.isEmpty)
    }

    @Test func choosingARetentionHandsItOnAndShowsTheResult() async throws {
        let bench = HistoryBench(retention: .oneDay)
        let model = bench.model()
        bench.choosingFails = true
        await model.choose(.off)
        #expect(model.retention == .off)
        #expect(model.changeFailed)
        bench.choosingFails = false
        await model.choose(.oneHour)
        #expect(bench.chosen == [.off, .oneHour])
        #expect(model.retention == .oneHour)
        #expect(!model.changeFailed)
    }

    @Test func copyHandsOnTheWholeText() async throws {
        let bench = HistoryBench(retention: .oneWeek)
        await bench.keepThree()
        let model = bench.model()
        await model.refresh()
        model.copy(model.rows[2])
        #expect(bench.copied == ["Dear Sam,\nthe tape is in the post."])
    }

    @Test func aListingThatFailsKeepsTheRowsItHad() async throws {
        let bench = HistoryBench(retention: .oneWeek)
        await bench.keepThree()
        let model = bench.model()
        await model.refresh()
        let shown = model.rows
        await bench.dictations.failTheNextListing()
        await model.refresh()
        #expect(model.rows == shown)
    }

    @Test func clearingAFailedDeleteHidesItsLine() async throws {
        let bench = HistoryBench(retention: .oneWeek)
        await bench.keepThree()
        let model = bench.model()
        await model.refresh()
        await bench.dictations.failTheNextChange()
        await model.delete(model.rows[0])
        #expect(model.changeFailed)
        model.clearChangeFailure()
        #expect(!model.changeFailed)
    }
}
