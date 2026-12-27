import XCTest
@testable import UsageCore

final class UsageTests: XCTestCase {
    private let now = ISO8601DateFormatter().date(from: "2026-12-27T06:30:00Z")!

    private func usage(_ json: String) -> Usage? { Usage(json: Data(json.utf8)) }

    private let full = """
    {"five_hour": {"utilization": 21.0, "resets_at": "2026-12-27T10:10:00+00:00"},
     "limits": [
       {"kind": "weekly_scoped", "percent": 91, "resets_at": null, "scope": {"model": {"display_name": "Opus"}}},
       {"kind": "weekly_all", "percent": 5, "resets_at": "2027-01-03T02:00:00.123456+00:00", "scope": null},
       {"kind": "session", "percent": 21, "resets_at": "2026-12-27T10:10:00+00:00", "scope": null},
       {"kind": "something_new", "percent": 3, "scope": null}],
     "meter": {"warning": 70.0, "critical": 85.0}}
    """

    func testReadsTheListInOrder() {
        let read = usage(full)
        XCTAssertEqual(read?.limits.map(\.name), ["Session (5 hours)", "Week", "Week, Opus"])
        XCTAssertEqual(Wording.title(read, now: now), "21% 3h 40m · 5% 6d")
        XCTAssertNotNil(read?.week?.resetsAt, "a time with fractions of a second")
    }

    func testReadsTheOlderFieldsWhenThereIsNoList() {
        let read = usage(#"{"five_hour": {"utilization": 40, "resets_at": null}, "seven_day": {"utilization": 12.6}}"#)
        XCTAssertEqual(Wording.title(read, now: now), "40% 5h · 13% 7d")
        XCTAssertEqual(read?.warningAt, 75)
        XCTAssertEqual(read?.criticalAt, 90)
    }

    func testLevelsComeFromTheAnswer() {
        let read = usage(full)
        XCTAssertEqual(read?.level(69), .normal)
        XCTAssertEqual(read?.level(70), .warning)
        XCTAssertEqual(read?.level(85), .critical)
    }

    func testAnAnswerWithNoLimitsIsRefused() {
        XCTAssertNil(usage("{}"))
        XCTAssertNil(usage("not json"))
        XCTAssertNil(usage(#"{"five_hour": null, "limits": []}"#))
    }

    func testAWindowThatEndedShowsADash() {
        let later = now.addingTimeInterval(5 * 3600)
        XCTAssertEqual(Wording.title(usage(full), now: later), "– 5h · 5% 6d")
        XCTAssertEqual(Wording.title(nil, now: now), "– 5h · – 7d")
    }

    func testTimeLeftInTheMenuBar() {
        func left(_ seconds: TimeInterval) -> String {
            Wording.left(Limit(kind: .week, name: "", percent: 0, resetsAt: now.addingTimeInterval(seconds)), length: "7d", now: now)
        }
        XCTAssertEqual(left(6 * 86_400 + 19 * 3600), "6d")
        XCTAssertEqual(left(86_400), "1d")
        XCTAssertEqual(left(86_399), "23h 59m")
        XCTAssertEqual(left(12 * 60), "12m")
        XCTAssertEqual(left(20), "1m")
        XCTAssertEqual(left(0), "7d")
        XCTAssertEqual(Wording.left(nil, length: "5h", now: now), "5h")
    }

    func testOnlyALimitStillRunningHasAColour() {
        let read = usage(#"{"limits": [{"kind": "session", "percent": 95, "resets_at": "2026-12-27T07:00:00Z"}]}"#)
        XCTAssertEqual(Wording.parts(read, now: now).map(\.level), [.critical, .normal])
        XCTAssertEqual(Wording.parts(read, now: now.addingTimeInterval(3600)).map(\.level), [.normal, .normal])
    }

    func testWording() {
        XCTAssertEqual(Wording.duration(30), "under a minute")
        XCTAssertEqual(Wording.duration(12 * 60), "12m")
        XCTAssertEqual(Wording.duration(3 * 3600 + 40 * 60), "3h 40m")
        XCTAssertEqual(Wording.duration(6 * 86_400 + 19 * 3600), "6d 19h")
        XCTAssertEqual(Wording.updated(now.addingTimeInterval(-20), now: now), "Updated just now")
        let session = usage(full)!.session!
        XCTAssertTrue(Wording.reset(session, now: now).hasPrefix("Resets in 3h 40m, "))
    }

    func testReadsTheLogin() {
        let login = Login(json: Data(#"{"claudeAiOauth": {"accessToken": "made-up", "expiresAt": 1798353000000}}"#.utf8))
        XCTAssertEqual(login?.token, "made-up")
        XCTAssertEqual(login?.isExpired(by: Date(timeIntervalSince1970: 1_798_352_999)), false)
        XCTAssertEqual(login?.isExpired(by: Date(timeIntervalSince1970: 1_798_353_000)), true)
        XCTAssertNil(Login(json: Data("{}".utf8)))
    }
}
