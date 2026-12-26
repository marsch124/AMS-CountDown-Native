import Foundation

// "How it works" as data, so a test can check it (one short sentence per line, 2–5 lines a part).
// The screens only draw it. The truth is the code: a line describes only what is on a screen in this version.
// 0.1 has words and signs only; pictures of the real screens follow (they are paused for every app until 31 Dec 2026).

public enum Guide {
    public static let appVersion = "0.1.1"

    /// One mark or colour with its meaning in a few plain words.
    public struct Sign: Sendable, Equatable, Identifiable {
        public let id: String
        public let symbol: String
        public let hex: String
        public let name: String
        public let meaning: String
        public init(id: String, symbol: String, hex: String, name: String, meaning: String) {
            self.id = id; self.symbol = symbol; self.hex = hex; self.name = name; self.meaning = meaning
        }
    }

    public struct Part: Sendable, Equatable, Identifiable {
        public let id: String
        public let title: String
        /// An SF Symbol.
        public let symbol: String
        public let hex: String
        public let lines: [String]
    }

    /// The colours of the parts (day). The app's Theme uses the same values.
    public enum Hex {
        public static let work = "4F46E5"
        public static let reminders = "BF2E9C"
        public static let storage = "5B6B7F"
        /// Alarms only.
        public static let alarm = "D92D20"
    }

    public static let parts: [Part] = [
        Part(id: "home", title: "Your countdowns", symbol: "hourglass", hex: Paint.all[0].hex, lines: [
            "Each countdown is a card with its picture, its name, its day and the days to go.",
            "Tap a card to open it.",
            "Hold a card and drag it to change the order.",
            "\"Add a countdown\" makes a new one with a name, a day, a colour and a picture.",
        ]),
        Part(id: "detail", title: "One countdown", symbol: "calendar", hex: Paint.all[1].hex, lines: [
            "The big number is the whole days after today; the line below counts the hours to midnight.",
            "Tap the number to see it as sleeps, weeks or per cent of the wait.",
            "Below are weeks, work days and weekends to go.",
            "The dots are the wait: one per week, filled when it is behind you.",
            "Share sends a picture of the countdown; Change opens its page with Save.",
        ]),
        Part(id: "work", title: "Work days", symbol: "briefcase.fill", hex: Hex.work, lines: [
            "Work days are Monday to Friday without the Swedish red days.",
            "Midsummer's Eve, Christmas Eve and New Year's Eve count as days off too.",
            "Type your vacation days in the countdown and the app takes them off.",
        ]),
        Part(id: "up", title: "Counting up", symbol: "calendar.badge.clock", hex: Paint.all[5].hex, lines: [
            "A countdown can count up from a day that has been.",
            "It shows days, weeks and months since, and the days to the next anniversary.",
            "A count-down whose day has come says \"It's here\".",
        ]),
        Part(id: "milestones", title: "Milestones and notices", symbol: "bell.fill", hex: Hex.reminders, lines: [
            "Milestones are round numbers such as 1 000, 365, 100, 30 and 7 days.",
            "Open a countdown after passing one and confetti falls.",
            "With notices on, this device tells you at 9 in the morning on each milestone and on the day.",
            "The bell on a countdown's page leaves that countdown out.",
        ]),
        Part(id: "data", title: "Your data", symbol: "icloud.fill", hex: Hex.storage, lines: [
            "Everything is kept in iCloud and shows on your iPhone, iPad and Mac.",
            "Every change is saved on the device at once, also without internet.",
            "A safety copy is made each day you use the app; Settings can put one back.",
            "\"Bring in from the web app\" in Settings reads a copy saved by the web CountDown.",
        ]),
    ]

    public static let signs: [Sign] = [
        Sign(id: "colour", symbol: "paintpalette.fill", hex: Paint.all[0].hex, name: "A countdown's colour", meaning: "Each countdown has the colour you gave it; it means nothing else."),
        Sign(id: "down", symbol: Mode.down.symbol, hex: Paint.all[1].hex, name: "Arrow down", meaning: "Counts down to a day."),
        Sign(id: "up", symbol: Mode.up.symbol, hex: Paint.all[5].hex, name: "Arrow up", meaning: "Counts up since a day."),
        Sign(id: "here", symbol: "party.popper.fill", hex: Paint.all[2].hex, name: "Party popper", meaning: "The day has come."),
        Sign(id: "flag", symbol: "flag.fill", hex: Paint.all[1].hex, name: "Flag", meaning: "The next milestone and its day."),
        Sign(id: "eye", symbol: "eye.fill", hex: Hex.work, name: "Eye", meaning: "What happened since you last looked."),
        Sign(id: "tap", symbol: "hand.tap.fill", hex: Paint.all[4].hex, name: "Tapping hand", meaning: "Tap the big number for sleeps, weeks or per cent."),
        Sign(id: "past", symbol: "circle.fill", hex: Paint.all[6].hex, name: "Filled dot", meaning: "A week (or month) of the wait that is behind you."),
        Sign(id: "ahead", symbol: "circle", hex: Paint.all[6].hex, name: "Pale dot", meaning: "A week (or month) still ahead."),
        Sign(id: "now", symbol: "smallcircle.filled.circle.fill", hex: Paint.all[6].hex, name: "Dot with a ring", meaning: "The week (or month) you are in."),
        Sign(id: "bell", symbol: "bell.fill", hex: Hex.reminders, name: "Bell", meaning: "This device tells you at this countdown's milestones and on its day."),
        Sign(id: "bellOff", symbol: "bell.slash.fill", hex: Hex.reminders, name: "Bell with a line", meaning: "No notices: switched off for this countdown, or for this device."),
        Sign(id: "badge", symbol: "app.badge.fill", hex: Hex.reminders, name: "Number on the app's icon", meaning: "The days of your first countdown."),
        Sign(id: "share", symbol: "square.and.arrow.up", hex: Paint.all[3].hex, name: "Box with an arrow", meaning: "Share a picture of the countdown."),
        Sign(id: "cloud", symbol: "icloud.fill", hex: Hex.storage, name: "Grey cloud", meaning: "A line about iCloud and saving."),
        Sign(id: "alarm", symbol: "exclamationmark.triangle.fill", hex: Hex.alarm, name: "Red triangle", meaning: "Something could not be saved or read, or is not allowed."),
    ]
}
