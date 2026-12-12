import Foundation
import TestFixtures
import Testing
import VocalAppCore
import VocalCore

@Suite struct RetentionSettingTests {
    private let temporary: TemporaryDefaults
    private let setting: RetentionSetting

    init() throws {
        temporary = try TemporaryDefaults()
        setting = RetentionSetting(defaults: temporary.defaults)
    }

    @Test func retentionIsOneDayUntilChosen() {
        #expect(setting.read() == .oneDay)
    }

    @Test func aChosenRetentionReadsBack() {
        setting.write(.oneHour)

        #expect(setting.read() == .oneHour)
    }
}
