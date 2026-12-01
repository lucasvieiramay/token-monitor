import Testing
import Foundation
@testable import UsageCore

@Suite struct FormattingTests {
    var utc: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    // 2026-11-30 15:00:00 UTC (Monday)
    let now = Date(timeIntervalSince1970: 1_796_050_800)

    @Test func levels() {
        #expect(UsageLevel(percent: 79.9) == .normal)
        #expect(UsageLevel(percent: 80) == .warning)
        #expect(UsageLevel(percent: 94.9) == .warning)
        #expect(UsageLevel(percent: 95) == .critical)
    }

    @Test func relative() {
        #expect(ResetFormatter.relative(until: now.addingTimeInterval(45 * 60), now: now) == "45 min")
        #expect(ResetFormatter.relative(until: now.addingTimeInterval(2 * 3600 + 13 * 60), now: now) == "2h 13m")
        #expect(ResetFormatter.relative(until: now.addingTimeInterval(3 * 86400 + 4 * 3600), now: now) == "3d 4h")
        #expect(ResetFormatter.relative(until: now.addingTimeInterval(-5), now: now) == "now")
        #expect(ResetFormatter.relative(until: now.addingTimeInterval(20 * 3600), now: now) == "20h")
    }

    @Test func describeSameDayAndOtherDay() {
        let sameDay = now.addingTimeInterval(2 * 3600 + 40 * 60)
        #expect(ResetFormatter.describe(sameDay, now: now, calendar: utc) == "resets in 2h 40m (at 17:40)")
        let nextWeek = now.addingTimeInterval(7 * 86400 - 6 * 3600)
        #expect(ResetFormatter.describe(nextWeek, now: now, calendar: utc)?.hasSuffix("(Mon at 09:00)") == true)
        #expect(ResetFormatter.describe(nil, now: now) == nil)
    }

    @Test func age() {
        #expect(AgeFormatter.describe(since: now.addingTimeInterval(-20), now: now) == "just now")
        #expect(AgeFormatter.describe(since: now.addingTimeInterval(-125), now: now) == "2 min ago")
    }
}
