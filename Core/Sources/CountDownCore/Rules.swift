import Foundation

// The counting rules, carried over from the web CountDown 1.11 so every number stays what he knows.
// No screen and no disk here; all of it is tested.
//
// 🚨 "Days to go" are the WHOLE days after today: on the day before the big day the number is 0 and the line
// below it counts the hours to midnight. The web app counted like this, so this app does too.

public enum Count {
    /// Whole days from one day to another ("2027-01-01" → "2027-01-03" = 2). nil when a text is no day.
    public static func days(from a: String, to b: String, calendar: Calendar = .current) -> Int? {
        guard let x = Day.date(a, calendar: calendar), let y = Day.date(b, calendar: calendar) else { return nil }
        return calendar.dateComponents([.day], from: x, to: y).day
    }

    /// Where a countdown stands on a day.
    public enum Phase: Equatable, Sendable {
        /// The day is still ahead: whole days after today.
        case waiting(left: Int)
        /// A count-down whose day has come: days since (0 = today is the day).
        case arrived(since: Int)
        /// A count-up: days since its day.
        case counting(since: Int)
    }
    public static func phase(_ c: Countdown, today: String, calendar: Calendar = .current) -> Phase {
        let between = days(from: today, to: c.day, calendar: calendar) ?? 0
        if between > 0 { return .waiting(left: between - 1) }
        return c.knownMode == .up ? .counting(since: -between) : .arrived(since: -between)
    }

    /// "1 year, 10 months, 5 days" — as you would say it.
    public static func spoken(from a: String, to b: String, calendar: Calendar = .current) -> String {
        guard let x = Day.date(a, calendar: calendar), let y = Day.date(b, calendar: calendar) else { return "" }
        let c = calendar.dateComponents([.year, .month, .day], from: x, to: y)
        let (yy, mm, dd) = (c.year ?? 0, c.month ?? 0, c.day ?? 0)
        var parts: [String] = []
        if yy != 0 { parts.append("\(yy) \(yy == 1 ? "year" : "years")") }
        if mm != 0 { parts.append("\(mm) \(mm == 1 ? "month" : "months")") }
        parts.append("\(dd) \(dd == 1 ? "day" : "days")")
        return parts.joined(separator: ", ")
    }
    /// Whole months between two days.
    public static func months(from a: String, to b: String, calendar: Calendar = .current) -> Int {
        guard let x = Day.date(a, calendar: calendar), let y = Day.date(b, calendar: calendar) else { return 0 }
        return calendar.dateComponents([.month], from: x, to: y).month ?? 0
    }

    // MARK: Work days

    /// Easter Sunday of a year (Gauss), as (month, day).
    static func easter(_ y: Int) -> (month: Int, day: Int) {
        let a = y % 19, b = y / 100, c = y % 100, d = b / 4, e = b % 4
        let f = (b + 8) / 25, g = (b - f + 1) / 3, h = (19 * a + b - d - g + 15) % 30
        let i = c / 4, k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7, m = (a + 11 * h + 22 * l) / 451
        return ((h + l - 7 * m + 114) / 31, ((h + l - 7 * m + 114) % 31) + 1)
    }

    private static let utc: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC") ?? .gmt; return c }()

    /// The Swedish red days of a year, and the three eves nobody works on (Midsummer's Eve, Christmas Eve,
    /// New Year's Eve), as day texts. The ones that always fall on a weekend are left out: only Monday to Friday counts.
    public static func swedishDaysOff(_ year: Int) -> Set<String> {
        let cal = utc
        func text(_ m: Int, _ d: Int, plus: Int = 0) -> String? {
            guard let base = cal.date(from: DateComponents(year: year, month: m, day: d)),
                  let out = cal.date(byAdding: .day, value: plus, to: base) else { return nil }
            return Day.text(out, calendar: cal)
        }
        let e = easter(year)
        var out: [String?] = [
            text(1, 1), text(1, 6),
            text(e.month, e.day, plus: -2), text(e.month, e.day, plus: 1), text(e.month, e.day, plus: 39),
            text(5, 1), text(6, 6),
            text(12, 24), text(12, 25), text(12, 26), text(12, 31),
        ]
        // Midsummer's Eve: the Friday from 19 to 25 June.
        for d in 19...25 {
            if let day = cal.date(from: DateComponents(year: year, month: 6, day: d)), cal.component(.weekday, from: day) == 6 { out.append(text(6, d)) }
        }
        return Set(out.compactMap { $0 })
    }

    /// Monday to Friday BETWEEN `from` and `to` (neither of the two counted, like the big number), without the
    /// Swedish days off; and the Saturdays in the same span. Remembered, so a far-off day is walked through once.
    public static func workAndWeekends(after from: String, before to: String) -> (work: Int, weekends: Int) {
        let key = from + ">" + to
        memoLock.lock(); let known = memo[key]; memoLock.unlock()
        if let known { return known }
        let out = walk(from, to)
        memoLock.lock(); if memo.count > 200 { memo.removeAll() }; memo[key] = out; memoLock.unlock()
        return out
    }
    nonisolated(unsafe) private static var memo: [String: (work: Int, weekends: Int)] = [:]
    private static let memoLock = NSLock()
    private static func walk(_ from: String, _ to: String) -> (work: Int, weekends: Int) {
        let cal = utc
        guard let start = Day.date(from, calendar: cal), let end = Day.date(to, calendar: cal), start < end else { return (0, 0) }
        var off: [Int: Set<String>] = [:]
        var work = 0, weekends = 0
        var d = start
        while true {
            guard let next = cal.date(byAdding: .day, value: 1, to: d), next < end else { break }
            d = next
            let w = cal.component(.weekday, from: d)          // 1 = Sunday, 7 = Saturday
            if w == 7 { weekends += 1 }
            if w != 1 && w != 7 {
                let y = cal.component(.year, from: d)
                if off[y] == nil { off[y] = swedishDaysOff(y) }
                if !(off[y] ?? []).contains(Day.text(d, calendar: cal)) { work += 1 }
            }
        }
        return (work, weekends)
    }

    // MARK: Milestones

    public static let milestones = [2000, 1500, 1000, 900, 800, 700, 600, 500, 400, 365, 300, 250, 200, 180, 150, 100, 90, 60, 50, 30, 21, 14, 10, 7, 3, 2, 1]

    /// The next milestone and the day the app will show it. nil = none left.
    public static func nextMilestone(_ c: Countdown, today: String, calendar: Calendar = .current) -> (days: Int, day: String)? {
        switch phase(c, today: today, calendar: calendar) {
        case .waiting(let left):
            guard let v = milestones.first(where: { $0 < left }), let day = Day.adding(c.day, days: -(v + 1), calendar: calendar) else { return nil }
            return (v, day)
        case .counting(let since):
            guard let v = milestones.reversed().first(where: { $0 > since }), let day = Day.adding(c.day, days: v, calendar: calendar) else { return nil }
            return (v, day)
        case .arrived: return nil
        }
    }

    /// The milestone passed between the number last seen and the number now; nil = none (or nothing seen before).
    public static func crossed(from prev: Int?, to current: Int, counting up: Bool) -> Int? {
        guard let prev, prev != current else { return nil }
        if up { return prev < current ? milestones.filter { prev < $0 && $0 <= current }.max() : nil }
        return prev > current ? milestones.filter { current <= $0 && $0 < prev }.min() : nil
    }

    // MARK: The wait so far

    public struct Wait: Equatable, Sendable {
        /// 0…100: how much of the wait is behind you.
        public var percent: Double
        /// One dot per week, or per month for a long wait.
        public var dots: Int
        public var passed: Int
        public var inMonths: Bool
    }
    public static func wait(_ c: Countdown, today: String, calendar: Calendar = .current) -> Wait {
        let total = max(0, days(from: c.startDay, to: c.day, calendar: calendar) ?? 0)
        let done = max(0, days(from: c.startDay, to: today, calendar: calendar) ?? 0)
        let pct = total > 0 ? min(100, max(0, Double(done) / Double(total) * 100)) : 0
        var dots = max(1, Int((Double(total) / 7).rounded(.up)))
        var passed = min(dots - 1, done / 7)
        var months = false
        if dots > 120 {
            months = true
            dots = max(1, Int((Double(total) / 30.44).rounded()))
            passed = min(dots - 1, Int(Double(done) / 30.44))
        }
        return Wait(percent: pct, dots: dots, passed: max(0, passed), inMonths: months)
    }

    /// Days to the next time the day comes round (for a count-up).
    public static func toAnniversary(_ day: String, today: String, calendar: Calendar = .current) -> Int? {
        guard let d = Day.date(day, calendar: calendar), let t = Day.date(today, calendar: calendar) else { return nil }
        let md = calendar.dateComponents([.month, .day], from: d)
        let year = calendar.component(.year, from: t)
        for y in year...(year + 1) {
            guard let next = calendar.date(from: DateComponents(year: y, month: md.month, day: md.day)) else { continue }
            if next > t { return calendar.dateComponents([.day], from: t, to: next).day }
        }
        return nil
    }

    // MARK: The big number

    public enum Unit: String, CaseIterable, Sendable { case days, sleeps, weeks, percent, months }
    public static func units(_ phase: Phase) -> [Unit] {
        switch phase {
        case .waiting: [.days, .sleeps, .weeks, .percent]
        case .counting: [.days, .weeks, .months]
        case .arrived: [.days]
        }
    }
    /// The big number and the words under it.
    public static func big(_ c: Countdown, unit: Unit, today: String, calendar: Calendar = .current) -> (number: String, label: String) {
        switch phase(c, today: today, calendar: calendar) {
        case .waiting(let left):
            switch unit {
            case .sleeps: return (grouped(left), left == 1 ? "SLEEP TO GO" : "SLEEPS TO GO")
            case .weeks: return (String(format: "%.1f", Double(left) / 7), "WEEKS TO GO")
            case .percent: return (String(format: "%.1f%%", wait(c, today: today, calendar: calendar).percent), "OF THE WAIT DONE")
            default: return (grouped(left), left == 1 ? "DAY TO GO" : "DAYS TO GO")
            }
        case .counting(let since):
            switch unit {
            case .weeks: return (String(format: "%.1f", Double(since) / 7), "WEEKS SINCE")
            case .months:
                let m = months(from: c.day, to: today, calendar: calendar)
                return (grouped(m), m == 1 ? "MONTH SINCE" : "MONTHS SINCE")
            default: return (grouped(since), since == 1 ? "DAY SINCE" : "DAYS SINCE")
            }
        case .arrived(let since):
            return (grouped(since), since == 1 ? "DAY AGO" : "DAYS AGO")
        }
    }

    /// 1234 → "1 234" (a thin gap, never a comma or a point: both mean decimals somewhere).
    public static func grouped(_ n: Int) -> String {
        let digits = String(abs(n))
        var out = ""
        for (i, ch) in digits.enumerated() {
            if i > 0 && (digits.count - i) % 3 == 0 { out.append("\u{202F}") }
            out.append(ch)
        }
        return (n < 0 ? "−" : "") + out
    }

    // MARK: Since you last looked

    /// "Since you last looked: 5 days gone, 3 of them work days". nil when it was under two days.
    public static func sinceLastLook(lastDay: String?, today: String) -> (gone: Int, work: Int)? {
        guard let lastDay, let gone = days(from: lastDay, to: today, calendar: utc), gone >= 2 else { return nil }
        return (gone, workAndWeekends(after: lastDay, before: Day.adding(today, days: 1, calendar: utc) ?? today).work)
    }

    // MARK: Order and new ones

    /// The colour a new countdown starts with: the first one no countdown has yet.
    public static func freeColour(in data: CountDownData) -> Int {
        let used = Set(data.live.map { $0.paint.id })
        return Paint.all.first { !used.contains($0.id) }?.id ?? data.live.count % Paint.all.count
    }
    public static func nextOrder(in data: CountDownData) -> Int { (data.live.map(\.order).max() ?? -1) + 1 }

    /// The live countdowns in a new order (ids as they shall stand). Only the ones that moved are stamped, and with
    /// a stamp of their own (`orderAt`): a new order never overwrites a change made to a countdown on another device.
    public static func reordered(_ data: CountDownData, ids: [String], now: Date = .stamp) -> CountDownData {
        var out = data
        for (n, id) in ids.enumerated() {
            guard let i = out.countdowns.firstIndex(where: { $0.id == id }), out.countdowns[i].order != n else { continue }
            out.countdowns[i].order = n; out.countdowns[i].orderAt = now
        }
        return out
    }
    /// Soonest first; the ones that count up (or have arrived) after them, newest day first.
    public static func byDate(_ data: CountDownData, today: String) -> [String] {
        let ahead = data.live.filter { $0.day > today }.sorted { ($0.day, $0.id) < ($1.day, $1.id) }
        let behind = data.live.filter { $0.day <= today }.sorted { ($0.day, $0.id) > ($1.day, $1.id) }
        return (ahead + behind).map(\.id)
    }
}

// MARK: - Notices

/// Which notices wait on a device: one at each milestone and one on the day, at 9 in the morning.
public enum Notices {
    public struct Notice: Equatable, Sendable, Identifiable {
        public var id: String
        public var day: String
        public var title: String
        public var body: String
    }
    /// A device holds at most 64 waiting notices: the nearest 60 are set, and set again whenever the app is opened.
    public static let most = 60

    public static func plan(_ data: CountDownData, today: String, calendar: Calendar = .current) -> [Notice] {
        var out: [Notice] = []
        for c in data.live where c.notify {
            switch Count.phase(c, today: today, calendar: calendar) {
            case .waiting(let left):
                for v in Count.milestones where v <= left {
                    guard let day = Day.adding(c.day, days: -(v + 1), calendar: calendar), day >= today else { continue }
                    out.append(Notice(id: "\(c.id)-\(v)", day: day, title: c.title, body: "\(Count.grouped(v)) \(v == 1 ? "day" : "days") to go."))
                }
                out.append(Notice(id: "\(c.id)-day", day: c.day, title: c.title, body: "Today is the day."))
            case .counting(let since):
                for v in Count.milestones where v >= since {
                    guard let day = Day.adding(c.day, days: v, calendar: calendar) else { continue }
                    out.append(Notice(id: "\(c.id)-\(v)", day: day, title: c.title, body: "\(Count.grouped(v)) \(v == 1 ? "day" : "days")."))
                }
                // The day coming round, for the next three years.
                if let d = Day.date(c.day, calendar: calendar), let t = Day.date(today, calendar: calendar) {
                    let md = calendar.dateComponents([.year, .month, .day], from: d)
                    let year = calendar.component(.year, from: t)
                    for y in year...(year + 3) {
                        guard let next = calendar.date(from: DateComponents(year: y, month: md.month, day: md.day)), next >= t, let from = md.year, y > from else { continue }
                        let n = y - from
                        out.append(Notice(id: "\(c.id)-year\(n)", day: Day.text(next, calendar: calendar), title: c.title, body: "\(n) \(n == 1 ? "year" : "years") today."))
                    }
                }
            case .arrived(let since):
                // The day itself: its notice stays until 9 o'clock has passed.
                if since == 0 { out.append(Notice(id: "\(c.id)-day", day: c.day, title: c.title, body: "Today is the day.")) }
            }
        }
        return Array(out.sorted { ($0.day, $0.id) < ($1.day, $1.id) }.prefix(most))
    }
}

// MARK: - Bringing in the web app's countdowns

/// Reads a copy saved by the web CountDown ("Export my data") and makes countdowns of it.
public enum WebImport {
    public struct Result: Equatable {
        /// The ones that are new here.
        public var new: [Countdown]
        /// Already brought in before (also ones removed here since): left alone.
        public var already: Int
        /// Entries without a readable day.
        public var skipped: Int
    }

    /// The web app's five colours → this app's.
    static let colours = ["gold": 0, "sky": 1, "mint": 2, "rose": 3, "flame": 4]

    /// nil when the bytes are not a web CountDown copy at all.
    /// Brought-in countdowns carry this old, fixed stamp: the same file brought in on a second device then never
    /// wins over a change or a removal made since.
    public static let stamp = Date(timeIntervalSince1970: 1_600_000_000)

    public static func read(_ bytes: Data, into data: CountDownData, now: Date = WebImport.stamp, today: String = Day.today) -> Result? {
        guard let top = try? JSONSerialization.jsonObject(with: bytes) as? [String: Any] else { return nil }
        let state = (top["data"] as? [String: Any]) ?? top
        guard let items = state["items"] as? [[String: Any]] else { return nil }
        let have = Set(data.countdowns.map(\.id))
        var out = Result(new: [], already: 0, skipped: 0)
        var order = Count.nextOrder(in: data)
        for item in items {
            // A day more than a hundred years off is a slip of the hand (and the pickers do not hold it).
            guard let day = item["date"] as? String, Day.date(day) != nil,
                  let year = Int(day.prefix(4)), let thisYear = Int(today.prefix(4)), abs(year - thisYear) < 100 else { out.skipped += 1; continue }
            let webID = (item["id"] as? String) ?? day
            let id = "web-" + webID
            if have.contains(id) || out.new.contains(where: { $0.id == id }) { out.already += 1; continue }
            let vacation = (item["vacation"] as? Int) ?? Int((item["vacation"] as? String) ?? "") ?? 0
            let created = (item["created"] as? String).flatMap { Day.date($0) != nil ? $0 : nil }
            out.new.append(Countdown(
                id: id, name: (item["name"] as? String) ?? "",
                symbol: Symbols.forWebIcon((item["icon"] as? String) ?? ""),
                colour: colours[(item["accent"] as? String) ?? ""] ?? 0, day: day,
                mode: (item["mode"] as? String) == "up" ? .up : .down,
                vacation: min(max(vacation, Countdown.vacationRange.lowerBound), Countdown.vacationRange.upperBound),
                startDay: created ?? today, order: order, now: now))
            order += 1
        }
        return out
    }
}
