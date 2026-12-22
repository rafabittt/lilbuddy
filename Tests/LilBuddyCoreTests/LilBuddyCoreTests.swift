import XCTest
@testable import LilBuddyCore

final class CPUPauseRuleTests: XCTestCase {
    func testNeedsThreeReadingsBeforePausing() {
        var r = CPUPauseRule()
        XCTAssertNil(r.add(100))
        XCTAssertNil(r.add(100))
        XCTAssertEqual(r.add(100), true)
        XCTAssertTrue(r.isHigh)
    }

    func testShortSpikeDoesNotPause() {
        var r = CPUPauseRule()
        for v in [20.0, 20, 100] { XCTAssertNil(r.add(v)) }   // média 46,7%
        XCTAssertFalse(r.isHigh)
    }

    func testPausesAtExactlyEightyFive() {
        var r = CPUPauseRule()
        _ = r.add(85); _ = r.add(85)
        XCTAssertEqual(r.add(85), true)
    }

    /// Entre 80% e 85% nada muda: quem andava continua andando, quem estava em pausa continua em pausa.
    func testBetweenEightyAndEightyFiveKeepsTheCurrentState() {
        var walking = CPUPauseRule()
        for _ in 0..<10 { XCTAssertNil(walking.add(84)) }
        XCTAssertFalse(walking.isHigh)

        var paused = CPUPauseRule()
        for _ in 0..<3 { _ = paused.add(95) }
        XCTAssertTrue(paused.isHigh)
        XCTAssertNil(paused.add(80))   // média 90
        XCTAssertNil(paused.add(80))   // média 85
        XCTAssertNil(paused.add(80))   // média 80: ainda não está abaixo de 80
        XCTAssertTrue(paused.isHigh)
        XCTAssertEqual(paused.add(79), false)   // média 79,7
        XCTAssertFalse(paused.isHigh)
    }

    func testResetForgetsOldReadingsAndReleases() {
        var r = CPUPauseRule()
        for _ in 0..<3 { _ = r.add(99) }
        XCTAssertEqual(r.reset(), false)
        XCTAssertEqual(r.usage, 0)
        XCTAssertNil(r.add(99))
        XCTAssertNil(r.add(99))   // ainda faltam leituras novas
        XCTAssertEqual(r.add(99), true)
    }

    func testReleaseOnlyReportsWhenPaused() {
        var r = CPUPauseRule()
        XCTAssertNil(r.release())
        for _ in 0..<3 { _ = r.add(90) }
        XCTAssertEqual(r.release(), false)
    }
}

final class StarPromptScheduleTests: XCTestCase {
    private let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }()
    private func day(_ d: Int, _ h: Int = 12) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: d, hour: h))!
    }

    func testNeverOnTheFirstDay() {
        var s = StarPromptSchedule()
        XCTAssertFalse(s.isDue(now: day(1, 9), calendar: cal))
        XCTAssertEqual(s.firstSeen, day(1, 9))
        XCTAssertFalse(s.isDue(now: day(1, 23), calendar: cal))
        XCTAssertTrue(s.isDue(now: day(2), calendar: cal))
    }

    func testNotNowWaitsThirtyDaysThreeTimesInAll() {
        var s = StarPromptSchedule(firstSeen: day(1))
        XCTAssertTrue(s.isDue(now: day(2, 10), calendar: cal))
        s.shown(now: day(2, 10))
        s.answered(.notNow)
        XCTAssertFalse(s.isDue(now: day(3), calendar: cal))
        XCTAssertFalse(s.isDue(now: day(32, 9), calendar: cal))
        XCTAssertTrue(s.isDue(now: day(32, 10), calendar: cal))
        s.shown(now: day(32))
        s.shown(now: day(62))
        XCTAssertFalse(s.isDue(now: day(400), calendar: cal))
    }

    func testEarlierVersionsDidNotCount() {
        func times(_ saved: Int?, _ last: Date?) -> Int {
            StarPromptSchedule.timesShown(saved: saved, firstSeen: day(1), lastShown: last, calendar: cal)
        }
        XCTAssertEqual(times(nil, nil), 0)
        XCTAssertEqual(times(nil, day(2)), 1)
        XCTAssertEqual(times(nil, day(6)), 5)
        XCTAssertEqual(times(2, day(60)), 2)
    }

    func testStarOrAlreadyDidStopsForGood() {
        for answer in [StarPromptSchedule.Answer.star, .alreadyDid] {
            var s = StarPromptSchedule(firstSeen: day(1))
            s.shown(now: day(2))
            s.answered(answer)
            XCTAssertFalse(s.isDue(now: day(20), calendar: cal))
        }
    }
}
