import XCTest
@testable import StackifoKit

final class StackifoKitTests: XCTestCase {

    private let decoder = JSONDecoder()

    private func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
        try decoder.decode(T.self, from: Data(json.utf8))
    }

    // MARK: - Decoding

    func testDecodeAccount() throws {
        let json = """
        {"status":"ok","user_id":1,
         "projects":[{"id":12,"name":"Website","slug":"website",
           "channels":[{"id":44,"name":"Signups","slug":"signups","icon":"🎉"}]}],
         "events":{"current":184,"max":500,"unlimited":false}}
        """
        let acc = try decode(Account.self, json)
        XCTAssertEqual(acc.userID, 1)
        XCTAssertEqual(acc.projects.first?.channels.first?.slug, "signups")
        XCTAssertEqual(acc.events.current, 184)
        XCTAssertEqual(acc.events.max, 500)
        XCTAssertFalse(acc.events.unlimited)
    }

    func testDecodeAccountProUnlimited() throws {
        let json = """
        {"status":"ok","user_id":4,"projects":[],
         "events":{"current":9001,"max":null,"unlimited":true}}
        """
        let acc = try decode(Account.self, json)
        XCTAssertNil(acc.events.max)
        XCTAssertTrue(acc.events.unlimited)
    }

    func testDecodeEventWithTagsAndChannel() throws {
        let json = """
        {"id":75510,"message":"New signup","created":"2026-07-01 18:42:10",
         "project_id":12,"project_name":"Website","project_slug":"website",
         "channel":{"id":44,"name":"Signups","slug":"signups","icon":"🎉"},
         "tags":{"plan":"pro","source":"landing"}}
        """
        let e = try decode(Event.self, json)
        XCTAssertEqual(e.id, 75510)
        XCTAssertEqual(e.projectSlug, "website")
        XCTAssertEqual(e.channel?.slug, "signups")
        XCTAssertEqual(e.tags["plan"], "pro")
        XCTAssertNotNil(e.createdDate)
    }

    func testDecodeEventDefaultsEmptyTags() throws {
        // Channel-scoped events omit project fields and may omit tags.
        let json = #"{"id":1,"message":"hi","created":"2026-01-15 10:00:00"}"#
        let e = try decode(Event.self, json)
        XCTAssertTrue(e.tags.isEmpty)
        XCTAssertNil(e.channel)
        XCTAssertNil(e.projectID)
    }

    func testDecodeEventsPage() throws {
        let json = """
        {"status":"ok","limit":20,"offset":0,"returned":20,
         "next_offset":20,"has_more":true,
         "events":[{"id":1,"message":"x","created":"2026-07-01 12:00:00","tags":{}}]}
        """
        let page = try decode(EventsPage.self, json)
        XCTAssertEqual(page.limit, 20)
        XCTAssertEqual(page.nextOffset, 20)
        XCTAssertEqual(page.hasMore, true)
        XCTAssertEqual(page.events.count, 1)
    }

    func testDecodeSearchResultsAsPage() throws {
        // Search responses carry only status + events.
        let json = """
        {"status":"ok","events":[
          {"id":9,"message":"found","created":"2026-07-01 12:00:00",
           "channel":{"id":44,"slug":"signups","name":"Signups","icon":"🎉"}}]}
        """
        let page = try decode(EventsPage.self, json)
        XCTAssertNil(page.limit)
        XCTAssertEqual(page.events.first?.message, "found")
    }

    func testDecodeProjectChannelsDaily() throws {
        let json = """
        {"status":"ok","project_id":12,"project_name":"Website","project_slug":"website",
         "range":"14d","days":14,"from":"2026-06-18","to":"2026-07-01",
         "channels":[{"id":44,"name":"Signups","slug":"signups","icon":"🎉","projectID":12,
           "dailyCounts":[{"date":"2026-06-18","count":3}],"all_time_total":412}],
         "all_time_total":{"44":412}}
        """
        let pc = try decode(ProjectChannels.self, json)
        XCTAssertEqual(pc.range, "14d")
        XCTAssertEqual(pc.channels.first?.allTimeTotal, 412)
        XCTAssertEqual(pc.channels.first?.dailyCounts?.first?.count, 3)
        XCTAssertNil(pc.channels.first?.hourlyCounts)
    }

    func testDecodeChannelSummary() throws {
        let json = """
        {"id":44,"name":"Signups","slug":"signups","icon":"🎉",
         "project_id":12,"project_name":"Website","project_slug":"website"}
        """
        let c = try decode(ChannelSummary.self, json)
        XCTAssertEqual(c.projectID, 12)
        XCTAssertEqual(c.projectSlug, "website")
    }

    // MARK: - Date parsing (Europe/London, DST-aware)

    private func utcDate(_ y: Int, _ mo: Int, _ d: Int, _ h: Int, _ mi: Int, _ s: Int) -> Date {
        var c = DateComponents()
        (c.year, c.month, c.day, c.hour, c.minute, c.second) = (y, mo, d, h, mi, s)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        return cal.date(from: c)!
    }

    func testTimestampParsedAsBSTInSummer() {
        // 19:35:33 London (BST, +1) == 18:35:33 UTC
        let parsed = "2026-07-01 19:35:33".asStackifoDate
        XCTAssertEqual(parsed, utcDate(2026, 7, 1, 18, 35, 33))
    }

    func testTimestampParsedAsGMTInWinter() {
        // 10:00:00 London (GMT, +0) == 10:00:00 UTC
        let parsed = "2026-01-15 10:00:00".asStackifoDate
        XCTAssertEqual(parsed, utcDate(2026, 1, 15, 10, 0, 0))
    }

    func testMalformedTimestampReturnsNil() {
        XCTAssertNil("not-a-date".asStackifoDate)
    }

    // MARK: - Error classifiers

    func testErrorClassifiers() {
        XCTAssertTrue(StackifoError.api(status: 401, message: nil).isUnauthorized)
        XCTAssertTrue(StackifoError.api(status: 404, message: "Project not found").isNotFound)
        XCTAssertTrue(StackifoError.api(status: 409, message: nil).isConflict)
        XCTAssertTrue(StackifoError.api(status: 429, message: nil).isRateLimited)
        XCTAssertFalse(StackifoError.api(status: 500, message: nil).isUnauthorized)
    }

    // MARK: - ChartRange

    func testChartRangeRawValues() {
        XCTAssertEqual(ChartRange.today.rawValue, "today")
        XCTAssertEqual(ChartRange.days14.rawValue, "14d")
        XCTAssertEqual(ChartRange.months3.rawValue, "3m")
        XCTAssertEqual(ChartRange.year1.rawValue, "1y")
        XCTAssertEqual(ChartRange.allCases.count, 8)
    }
}
