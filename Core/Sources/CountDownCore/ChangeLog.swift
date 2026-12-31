import Foundation

// "What's new": every version, newest first. All words are plain English.

public struct ChangeEntry: Sendable, Equatable, Identifiable {
    public let version: String
    public let date: String
    public let new: [String]
    public let changed: [String]
    public let fixed: [String]
    public var id: String { version }
}

public enum ChangeLog {
    public static let entries: [ChangeEntry] = [
        ChangeEntry(version: "0.1.3", date: "31 Dec 2026", new: [], changed: [], fixed: [
            "The name of a countdown now stands in a box you can see, with an example in it, and so does the number of days off. Before: on the Mac the name field had no frame at all, so it was hard to see where to type.",
        ]),
        ChangeEntry(version: "0.1.2", date: "27 Dec 2026", new: [
            "CountDown has its own link, amscountdown://. Before: no other app could open it, and AMS Walk Through opened the old web page instead. Now: Walk Through 0.6.4 opens this app, on the page you left it on.",
        ], changed: [], fixed: []),
        ChangeEntry(version: "0.1.1", date: "26 Dec 2026", new: [], changed: [], fixed: [
            "Notices: one that came while the app was open could stop the app. Now it cannot.",
            "Notices: with notices or the number on the icon switched on, the app could stand still at the start while the device was slow to answer. Now the screen never waits for that.",
            "Notices: at every change all waiting notices were taken away and then set again, so closing the app at that moment could lose them. Now only those no longer needed go; the others stay in place.",
            "Notices: switched on here, but this device had never been asked to allow them (a new device set up from a backup, say): nothing came and nothing told you. Now the app asks, and says so if no notice can come.",
        ]),
        ChangeEntry(version: "0.1", date: "26 Dec 2026", new: [
            "The first version as a real app for iPhone, iPad and Mac. It does what the web CountDown 1.11 did, and your countdowns from there come across.",
            "The first screen is a list of cards: each countdown with its picture, its name, its day and the days to go, in its own colour.",
            "Open a countdown for the big number. It is the whole days after today, with the hours, minutes and seconds to midnight below it, as before.",
            "Tap the big number to see it as sleeps, as weeks or as per cent of the wait that is behind you.",
            "Below the number: years, months and days as you would say them, then weeks, work days and weekends to go.",
            "Work days are Monday to Friday without the Swedish red days and without Midsummer's Eve, Christmas Eve and New Year's Eve. Type your vacation days and the app shows the real work days left.",
            "The wait as dots: one dot per week (per month when the wait is long), filled when it is behind you.",
            "Milestones: 2 000, 1 500, 1 000, then every hundred, 365, 250, 180, 150, 90, 60, 50, 30, 21, 14, 10, 7, 3, 2 and 1 days. The countdown says which is next and on which day. Open it after passing one and confetti falls.",
            "New: notices. With notices on, the device tells you at 9 in the morning on each milestone and on the day itself. Each countdown has a bell to leave it out; the bell says \"Notices on\" only when notices are on for the device too. This replaces the calendar file of the web app.",
            "Counting up: a countdown can count the days since a day that has been, with weeks, months and the days to the next anniversary. Its milestones count upwards.",
            "A count-down whose day has come says \"It's here\" and counts the days since.",
            "Share sends a picture of a countdown.",
            "A countdown has a name, a day, a colour (8 to choose from) and a picture (about 100 of Apple's symbols, with a search).",
            "Hold a card and drag it to change the order. Settings can also sort them by day.",
            "The days of your first countdown can show as a number on the app's icon (iPhone and iPad; switched on in Settings).",
            "\"Since you last looked\": after two days or more away, the first screen says how many days went by and how many of them were work days.",
            "Your countdowns are kept in iCloud and show on your iPhone, iPad and Mac. Every change is also saved on the device, so the app works without internet. A safety copy is made every day you use the app.",
            "Settings can bring in a copy saved by the web CountDown (\"Export my data\" there). What was brought in before is left alone, so nothing comes twice.",
            "Settings has How it works, with Signs in this app, and What's new.",
        ], changed: [
            "The pictures are Apple's symbols now, not the hand-drawn ones of the web app. Each countdown brought in gets the symbol closest to its old picture.",
            "The colour \"flame\" of the web app is orange here: red tones are kept for alarms.",
            "\"Next milestone\" names the day on which the app really shows that number (the web app named the day after).",
            "Work days and weekends count the days between today and the day, like the big number. The web app also counted the day itself, so its figures could be 1 higher.",
            "The \"5 months, 16 days\" line counts the same days as the big number.",
            "Not carried over because iCloud and TestFlight do them: export and import of backups, the backup reminder, snapshots, and \"Check for app update\".",
        ], fixed: []),
    ]
    public static var newest: ChangeEntry { entries[0] }
}
