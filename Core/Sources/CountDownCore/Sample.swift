import Foundation

// Invented countdowns for pictures and screen tests (`-demo`). Nothing here is real.
public extension CountDownData {
    static func sample(now: Date = Date(), calendar: Calendar = .current) -> CountDownData {
        let today = Day.text(now, calendar: calendar)
        func day(_ offset: Int) -> String { Day.adding(today, days: offset, calendar: calendar) ?? today }
        let t = now.toMillisecond.addingTimeInterval(-86_400 * 30)
        return CountDownData(countdowns: [
            Countdown(id: "count-sabbatical", name: "Sabbatical", symbol: "sunset.fill", colour: 0, day: day(553), vacation: 20, startDay: day(-212), order: 0, now: t),
            Countdown(id: "count-trip", name: "Big trip", symbol: "airplane", colour: 1, day: day(167), vacation: 5, startDay: day(-120), order: 1, now: t),
            Countdown(id: "count-race", name: "City marathon", symbol: "figure.run", colour: 2, day: day(44), startDay: day(-96), order: 2, now: t),
            Countdown(id: "count-kitchen", name: "New kitchen", symbol: "hammer.fill", colour: 4, day: day(13), startDay: day(-40), order: 3, now: t),
            Countdown(id: "count-moved", name: "Since we moved", symbol: "house.fill", colour: 5, day: day(-1612), mode: .up, startDay: day(-1612), order: 4, now: t),
        ])
    }
}
