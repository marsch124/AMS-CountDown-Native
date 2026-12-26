import XCTest
@testable import CountDownCore

// The counting rules, with numbers worked out by hand. All values invented.
final class RulesTests: XCTestCase {
    private let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }()
    private func down(_ day: String, start: String = "2027-01-01") -> Countdown { Countdown(id: "a", name: "Trip", day: day, startDay: start) }

    func testDaysToGoAreTheWholeDaysAfterToday() {
        XCTAssertEqual(Count.phase(down("2027-01-03"), today: "2027-01-01", calendar: cal), .waiting(left: 1))
        XCTAssertEqual(Count.phase(down("2027-01-02"), today: "2027-01-01", calendar: cal), .waiting(left: 0))
        XCTAssertEqual(Count.phase(down("2027-01-01"), today: "2027-01-01", calendar: cal), .arrived(since: 0))
        XCTAssertEqual(Count.phase(down("2026-12-30"), today: "2027-01-01", calendar: cal), .arrived(since: 2))
        var up = down("2026-12-30"); up.mode = Mode.up.rawValue
        XCTAssertEqual(Count.phase(up, today: "2027-01-01", calendar: cal), .counting(since: 2))
        up.day = "2027-02-01"      // a count-up whose day is still ahead waits like any other
        XCTAssertEqual(Count.phase(up, today: "2027-01-01", calendar: cal), .waiting(left: 30))
    }

    func testTheClockChangeNeverMovesADay() {
        var stockholm = Calendar(identifier: .gregorian); stockholm.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        // Winter today, summer-time target: still whole days.
        XCTAssertEqual(Count.days(from: "2027-01-10", to: "2027-07-10", calendar: stockholm), 181)
    }

    func testSpokenAsYouWouldSayIt() {
        XCTAssertEqual(Count.spoken(from: "2027-01-01", to: "2028-11-06", calendar: cal), "1 year, 10 months, 5 days")
        XCTAssertEqual(Count.spoken(from: "2027-01-01", to: "2027-01-02", calendar: cal), "1 day")
    }

    func testSwedishDaysOff() {
        let off = Count.swedishDaysOff(2027)
        for day in ["2027-01-01", "2027-01-06", "2027-03-26", "2027-03-29", "2027-05-06", "2027-05-01", "2027-06-06", "2027-06-25", "2027-12-24", "2027-12-25", "2027-12-26", "2027-12-31"] {
            XCTAssertTrue(off.contains(day), day)
        }
        XCTAssertEqual(off.count, 12)
    }

    func testWorkDaysLeaveOutWeekendsAndRedDays() {
        // The week with Good Friday 2027: Monday to Thursday.
        XCTAssertEqual(Count.workAndWeekends(after: "2027-03-21", before: "2027-03-28").work, 4)
        XCTAssertEqual(Count.workAndWeekends(after: "2027-03-21", before: "2027-03-28").weekends, 1)
        // Two weeks over Christmas and New Year 2026: 21–23 Dec and 28–30 Dec.
        XCTAssertEqual(Count.workAndWeekends(after: "2026-12-20", before: "2027-01-03").work, 6)
        XCTAssertEqual(Count.workAndWeekends(after: "2026-12-20", before: "2027-01-03").weekends, 2)
        XCTAssertEqual(Count.workAndWeekends(after: "2027-03-28", before: "2027-03-21").work, 0)
    }

    func testTheNextMilestoneNamesTheDayItShows() {
        let c = down("2027-04-21")
        XCTAssertEqual(Count.phase(c, today: "2027-01-01", calendar: cal), .waiting(left: 109))
        let next = Count.nextMilestone(c, today: "2027-01-01", calendar: cal)
        XCTAssertEqual(next?.days, 100); XCTAssertEqual(next?.day, "2027-01-10")
        XCTAssertEqual(Count.phase(c, today: "2027-01-10", calendar: cal), .waiting(left: 100))
        var up = down("2026-12-01"); up.mode = Mode.up.rawValue
        let upNext = Count.nextMilestone(up, today: "2027-01-01", calendar: cal)     // 31 days since → 50
        XCTAssertEqual(upNext?.days, 50); XCTAssertEqual(upNext?.day, "2027-01-20")
    }

    func testAMilestoneIsCrossedOnce() {
        XCTAssertEqual(Count.crossed(from: 102, to: 99, counting: false), 100)
        XCTAssertNil(Count.crossed(from: nil, to: 99, counting: false))
        XCTAssertNil(Count.crossed(from: 99, to: 99, counting: false))
        XCTAssertNil(Count.crossed(from: 99, to: 95, counting: false))
        XCTAssertEqual(Count.crossed(from: 98, to: 101, counting: true), 100)
    }

    func testTheWaitInDots() {
        let short = Count.wait(down("2027-03-12"), today: "2027-01-22", calendar: cal)     // 70 days, 21 done
        XCTAssertEqual(short.percent, 30, accuracy: 0.001)
        XCTAssertEqual(short.dots, 10); XCTAssertEqual(short.passed, 3); XCTAssertFalse(short.inMonths)
        let long = Count.wait(down("2028-07-01", start: "2025-01-01"), today: "2027-01-01", calendar: cal)     // 1 277 days
        XCTAssertTrue(long.inMonths); XCTAssertEqual(long.dots, 42)
        XCTAssertEqual(Count.wait(down("2027-01-01"), today: "2027-01-01", calendar: cal).percent, 0)     // no wait at all
    }

    func testTheBigNumber() {
        let c = down("2031-01-01")
        XCTAssertEqual(Count.big(c, unit: .days, today: "2027-01-01", calendar: cal).number, "1\u{202F}460")
        XCTAssertEqual(Count.big(down("2027-01-03"), unit: .days, today: "2027-01-01", calendar: cal).label, "DAY TO GO")
        XCTAssertEqual(Count.big(down("2027-01-16"), unit: .weeks, today: "2027-01-01", calendar: cal).number, "2.0")
        XCTAssertEqual(Count.toAnniversary("2020-03-01", today: "2027-01-01", calendar: cal), 59)
    }

    func testNoticesAtMilestonesAndOnTheDay() {
        let data = CountDownData(countdowns: [down("2027-01-20")])     // 18 whole days left
        let plan = Notices.plan(data, today: "2027-01-01", calendar: cal)
        XCTAssertEqual(plan.map(\.id), ["a-14", "a-10", "a-7", "a-3", "a-2", "a-1", "a-day"])
        XCTAssertEqual(plan.first?.day, "2027-01-05"); XCTAssertEqual(plan.last?.day, "2027-01-20")
        var quiet = data; quiet.countdowns[0].notify = false
        XCTAssertTrue(Notices.plan(quiet, today: "2027-01-01", calendar: cal).isEmpty)
        // Many countdowns never ask for more than a device can hold.
        let many = CountDownData(countdowns: (0..<12).map { Countdown(id: "c\($0)", name: "N", day: "2032-01-01", startDay: "2027-01-01", order: $0) })
        XCTAssertEqual(Notices.plan(many, today: "2027-01-01", calendar: cal).count, Notices.most)
    }

    func testTheWebAppsCopyComesAcrossOnce() throws {
        let copy = """
        {"app":"AMS CountDown","format":"amscd-backup","version":1,"data":{"version":1,"active":"x","items":[
        {"id":"one","name":"Big trip","icon":"plane","emoji":"","date":"2027-06-12","accent":"sky","created":"2026-09-14","mode":"down","vacation":5},
        {"id":"two","name":"Moved","icon":"house","date":"2021-05-15","accent":"flame","mode":"up"},
        {"id":"odd","name":"No day","date":"soon"}]}}
        """
        let first = try XCTUnwrap(WebImport.read(Data(copy.utf8), into: CountDownData()))
        XCTAssertEqual(first.new.map(\.id), ["web-one", "web-two"]); XCTAssertEqual(first.skipped, 1)
        XCTAssertEqual(first.new[0].symbol, "airplane"); XCTAssertEqual(first.new[0].colour, 1)
        XCTAssertEqual(first.new[0].vacation, 5); XCTAssertEqual(first.new[0].startDay, "2026-09-14")
        XCTAssertEqual(first.new[1].knownMode, .up); XCTAssertEqual(first.new[1].colour, 4)
        var have = CountDownData(countdowns: first.new)
        have.countdowns[1].meta.deletedAt = .stamp     // removed here since: it does not come back
        let again = try XCTUnwrap(WebImport.read(Data(copy.utf8), into: have))
        XCTAssertTrue(again.new.isEmpty); XCTAssertEqual(again.already, 2)
        XCTAssertNil(WebImport.read(Data("hello".utf8), into: CountDownData()))
    }

    func testOrderAndSortByDay() {
        let data = CountDownData(countdowns: [
            Countdown(id: "far", name: "Far", day: "2029-01-01", order: 0), Countdown(id: "near", name: "Near", day: "2027-02-01", order: 1),
            Countdown(id: "past", name: "Past", day: "2020-01-01", mode: .up, order: 2),
        ])
        XCTAssertEqual(Count.byDate(data, today: "2027-01-01"), ["near", "far", "past"])
        let moved = Count.reordered(data, ids: ["near", "far", "past"], now: Date(timeIntervalSince1970: 2_000_000_000))
        XCTAssertEqual(moved.live.map(\.id), ["near", "far", "past"])
        XCTAssertEqual(moved.countdown("past")?.meta.modifiedAt, data.countdown("past")?.meta.modifiedAt, "one that did not move is not stamped")
        XCTAssertEqual(Count.freeColour(in: data), 1)
    }

    func testEverySymbolIsThereOnce() {
        XCTAssertEqual(Set(Symbols.all.map(\.symbol)).count, Symbols.all.count)
        XCTAssertEqual(Symbols.forWebIcon("sunset"), "sunset.fill"); XCTAssertEqual(Symbols.forWebIcon("?"), "hourglass")
        XCTAssertEqual(Symbols.search("retire").map(\.symbol), ["sunset.fill"])
    }

    func testSinceYouLastLooked() {
        XCTAssertNil(Count.sinceLastLook(lastDay: "2027-03-20", today: "2027-03-21"))
        let s = Count.sinceLastLook(lastDay: "2027-03-21", today: "2027-03-28")
        XCTAssertEqual(s?.gone, 7); XCTAssertEqual(s?.work, 4)
    }

    /// Found by the second reviewer, 0.1: the day's own notice must still be planned on the day itself.
    func testTodaysNoticeStaysInThePlan() {
        let trip = Countdown(id: "t", name: "Trip", day: "2027-03-11")
        let onTheDay = Notices.plan(CountDownData(countdowns: [trip]), today: "2027-03-11")
        XCTAssertEqual(onTheDay.map(\.id), ["t-day"])
        // 7 days to go shows on 3 March: that morning's notice is still planned.
        let milestoneDay = Notices.plan(CountDownData(countdowns: [trip]), today: "2027-03-03")
        XCTAssertTrue(milestoneDay.contains { $0.id == "t-7" && $0.day == "2027-03-03" })
    }

    /// A new order on one device never undoes a rename or a removal on another.
    func testANewOrderKeepsTheOtherDevicesChange() {
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        let a = Countdown(id: "a", name: "A", day: "2027-03-11", order: 0, now: t0)
        let b = Countdown(id: "b", name: "B", day: "2027-04-11", order: 1, now: t0)
        var phone = CountDownData(countdowns: [a, b])
        phone.countdowns[0].name = "Renamed"; phone.countdowns[0].meta.modifiedAt = t0.addingTimeInterval(60)
        let mac = Count.reordered(CountDownData(countdowns: [a, b]), ids: ["b", "a"], now: t0.addingTimeInterval(300))
        for merged in [CountDownData.merged(phone, mac), CountDownData.merged(mac, phone)] {
            XCTAssertEqual(merged.countdown("a")?.name, "Renamed")
            XCTAssertEqual(merged.live.map(\.id), ["b", "a"])
        }
    }

    /// The same web copy brought in on a second device never wins over a change made since.
    func testBringingInTwiceNeverUndoesAChange() {
        let file = Data(#"{"items":[{"id":"x","name":"Old name","date":"2027-05-01","icon":"party","accent":"sky"}]}"#.utf8)
        let first = WebImport.read(file, into: CountDownData(), today: "2026-12-26")!.new
        XCTAssertEqual(first.first?.symbol, "balloon.fill")
        var phone = CountDownData(countdowns: first)
        phone.countdowns[0].name = "New name"; phone.countdowns[0].meta.modifiedAt = Date(timeIntervalSince1970: 1_800_000_000)
        let mac = CountDownData(countdowns: WebImport.read(file, into: CountDownData(), today: "2026-12-27")!.new)
        XCTAssertEqual(CountDownData.merged(mac, phone).countdown("web-x")?.name, "New name")
        XCTAssertEqual(CountDownData.merged(phone, mac).countdown("web-x")?.name, "New name")
    }
}
