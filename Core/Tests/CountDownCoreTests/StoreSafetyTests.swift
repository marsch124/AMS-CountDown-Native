import XCTest
@testable import CountDownCore

// Nothing is lost when two copies of the file meet or when a copy is put back. All values invented.
final class StoreSafetyTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 1_790_000_000)
    private let cal = Calendar(identifier: .gregorian)
    private func sample() -> CountDownData { CountDownData.sample(now: Date(timeIntervalSince1970: 1_798_000_000), calendar: cal) }

    func testTheNewestChangeWinsWhicheverCopyComesFirst() {
        var phone = Countdown(id: "c1", name: "Trip", day: "2027-03-01", now: t0)
        let pad = phone
        phone.day = "2027-03-05"; phone.meta.modifiedAt = t0.addingTimeInterval(60)
        let a = CountDownData.merged(CountDownData(countdowns: [phone]), CountDownData(countdowns: [pad]))
        let b = CountDownData.merged(CountDownData(countdowns: [pad]), CountDownData(countdowns: [phone]))
        XCTAssertEqual(a, b)
        XCTAssertEqual(a.countdowns[0].day, "2027-03-05")
    }

    func testARemovedCountdownStaysRemoved() {
        var c = Countdown(id: "c1", name: "Trip", day: "2027-03-01", now: t0)
        let old = c
        c.meta.deletedAt = t0.addingTimeInterval(60); c.meta.modifiedAt = t0.addingTimeInterval(60)
        let merged = CountDownData.merged(CountDownData(countdowns: [old]), CountDownData(countdowns: [c]))
        XCTAssertTrue(merged.countdowns[0].isRemoved)
        XCTAssertTrue(merged.live.isEmpty)
        XCTAssertFalse(merged.holdsNothing, "the tombstone is what carries the removal to the other devices")
    }

    func testAnUnreadableRecordIsKeptAsItIs() throws {
        let text = """
        {"format":1,"countdowns":[{"id":"ok","name":"Trip","day":"2027-03-01"},{"id":"odd","day":20270301,"name":7}]}
        """
        let d = try JSONDecoder.app.decode(CountDownData.self, from: Data(text.utf8))
        XCTAssertEqual(d.countdowns.count, 1)
        XCTAssertEqual(d.unreadableCountdowns.count, 1)
        let again = try JSONDecoder.app.decode(CountDownData.self, from: JSONEncoder.app.encode(d))
        XCTAssertEqual(again.unreadableCountdowns, d.unreadableCountdowns, "written back untouched")
    }

    func testAFileFromANewerVersionIsKnown() throws {
        let d = try JSONDecoder.app.decode(CountDownData.self, from: Data(#"{"format":2,"countdowns":[]}"#.utf8))
        XCTAssertTrue(d.isFromNewerVersion)
        XCTAssertFalse(CountDownData().isFromNewerVersion)
        XCTAssertTrue(CountDownData().holdsNothing)
    }

    func testTheSampleSurvivesTheFile() throws {
        let d = sample()
        let back = try JSONDecoder.app.decode(CountDownData.self, from: JSONEncoder.app.encode(d))
        XCTAssertEqual(back, d)
        XCTAssertTrue(DataGuard.bytesHold(try JSONEncoder.app.encode(d), d))
    }

    func testPuttingACopyBackHoldsOnEveryDevice() {
        let copy = sample()
        var now = copy
        now.countdowns[0].day = "2040-01-01"; now.countdowns[0].meta.modifiedAt = t0.addingTimeInterval(9_000_000)
        now.countdowns.append(Countdown(id: "extra", name: "Extra", day: "2027-01-01", now: t0.addingTimeInterval(9_000_000)))
        let out = DataGuard.restored(copy: copy, current: now, now: t0.addingTimeInterval(9_500_000))
        XCTAssertEqual(out.removed, 1)
        let merged = CountDownData.merged(now, out.data)     // another device still has the unwanted newer state
        XCTAssertNil(merged.countdown("extra"))
        XCTAssertEqual(merged.countdown(copy.countdowns[0].id)?.day, copy.countdowns[0].day)
    }
}
