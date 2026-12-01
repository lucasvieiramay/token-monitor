import Testing
import Foundation
@testable import UsageCore

@Suite struct UsageParserTests {
    let now = Date(timeIntervalSince1970: 1_000)

    @Test func parsesFullResponse() throws {
        let json = """
        {"five_hour":{"utilization":42.5,"resets_at":"2026-11-30T20:40:00.123456+00:00"},
         "seven_day":{"utilization":13,"resets_at":"2026-12-07T09:00:00Z"},
         "seven_day_opus":{"utilization":7,"resets_at":null},
         "seven_day_sonnet":{"utilization":3.5,"resets_at":"2026-12-07T09:00:00Z"},
         "seven_day_oauth_apps":null,
         "extra_usage":{"is_enabled":false}}
        """
        let s = try UsageParser.parse(Data(json.utf8), fetchedAt: now)
        #expect(s.fiveHour?.utilization == 42.5)
        #expect(abs((s.fiveHour?.resetsAt?.timeIntervalSince1970 ?? 0) - UsageParser.parseDate("2026-11-30T20:40:00Z")!.timeIntervalSince1970) < 1)
        #expect(s.sevenDay?.utilization == 13)
        #expect(s.perModel.map(\.name) == ["Opus", "Sonnet"])
        #expect(s.perModel[0].window.resetsAt == nil)
        #expect(s.fetchedAt == now)
    }

    @Test func toleratesMissingAndNullFields() throws {
        let s = try UsageParser.parse(Data(#"{"five_hour":null,"seven_day":{"utilization":5}}"#.utf8))
        #expect(s.fiveHour == nil)
        #expect(s.sevenDay == UsageWindow(utilization: 5, resetsAt: nil))
        #expect(s.perModel.isEmpty)
    }

    @Test func rejectsNonObject() {
        #expect(throws: InvalidUsageResponse.self) { try UsageParser.parse(Data("[1]".utf8)) }
        #expect(throws: (any Error).self) { try UsageParser.parse(Data("nope".utf8)) }
    }

    @Test func parsesDatesWithAndWithoutFraction() {
        #expect(UsageParser.parseDate("2026-11-30T20:40:00Z") != nil)
        #expect(UsageParser.parseDate("2026-11-30T20:40:00.5+00:00") != nil)
        #expect(UsageParser.parseDate("garbage") == nil)
    }
}
