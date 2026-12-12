import Foundation
import Testing
import VocalAppCore

struct ExpiryScheduleTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func nothingKeptWaitsAnHour() {
        #expect(ExpirySchedule.wait(until: nil, now: now) == .seconds(3600))
    }

    @Test func aPastExpiryWaitsOneSecond() {
        #expect(ExpirySchedule.wait(until: now.addingTimeInterval(-5), now: now) == .seconds(1))
    }

    @Test func aFutureExpiryWaitsUntilIt() {
        #expect(ExpirySchedule.wait(until: now.addingTimeInterval(90), now: now) == .seconds(90))
    }

    @Test func aWaitUnderOneSecondIsRaisedToOneSecond() {
        #expect(ExpirySchedule.wait(until: now.addingTimeInterval(0.4), now: now) == .seconds(1))
    }

    @Test func anExpiryExactlyNowWaitsOneSecond() {
        #expect(ExpirySchedule.wait(until: now, now: now) == .seconds(1))
    }
}
