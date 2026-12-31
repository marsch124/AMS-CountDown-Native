# AMS CountDown — specification

Version 0.1 (26 Dec 2026). One SwiftUI target for iPhone, iPad and Mac (iOS 26, macOS 26). Rules in `Core/` (CountDownCore), screens in `App/`. Everything in this repository is invented.

## 1 What it is
A list of countdowns. Each counts the days to a day ahead ("count down") or since a day that has been ("count up"). It replaces the web app AMS CountDown 1.11, which stays as it is.

## 2 A countdown (stored fields)
`id`, `meta` (createdAt, modifiedAt, deletedAt), `name`, `symbol` (SF Symbol name), `colour` (0–7: Gold, Blue, Green, Pink, Orange, Violet, Indigo, Brown — no teal, no red), `day` ("2028-07-01"), `mode` (down/up), `vacation` (0–400 days off before the day), `startDay` ("Waiting since"), `order`, `orderAt` (the order's own stamp), `notify`.

## 3 Counting (Rules.swift, `Count`)
- Days to go = the whole days BETWEEN today and the day (neither counted). The ticker under it is the time to midnight. The day before the day shows 0 and the ticker.
- On the day and after (count down): "It's here!", "Today is the day." or "n days ago."
- Count up: days since the day; on a day ahead it behaves as a count down until the day.
- A tap on the big number turns it: days → sleeps (days + 1) → weeks (one decimal) → per cent of the wait behind you; count up: days → weeks → months.
- The line "5 months, 16 days": the same span as the big number, in calendar years, months and days.
- Tiles: full weeks (days / 7, rounded down), work days, weekends (Saturdays) — all for the days between today and the day.
- Work days: Monday to Friday without the Swedish days off: 1 Jan, 6 Jan, Good Friday, Easter Monday, Ascension Day, 1 May, 6 Jun, Midsummer's Eve (the Friday 19–25 Jun), 24, 25, 26 and 31 Dec. "Real work days" = work days minus the days off typed in.
- Results are remembered (a small cache), and the day pickers allow 100 years either way.
- The wait as dots: one per week from "Waiting since" to the day; one per month when there are more than 120 weeks. Filled = behind you, ring = now.
- Milestones: 2000, 1500, 1000, 900 … 400, 365, 300, 250, 200, 180, 150, 100, 90, 60, 50, 30, 21, 14, 10, 7, 3, 2, 1. "Next milestone" names the day the app shows that number. Opening a countdown after its number passed one drops confetti for 5 seconds (the last number seen is kept per device).
- Count up: the same milestones upwards, and the anniversary (days to it on a tile).
- "Since you last looked": at a start or a day change after 2 days or more away: days gone and work days among them.

## 4 Screens
- **The list**: cards in each countdown's colour (picture, name, day, big number, "DAYS TO GO"/"DAYS SINCE"/"IT'S HERE"). Hold and drag to change the order. "Add a countdown" is the main button, in the first colour no countdown uses. The gear opens Settings. From 700 points wide (iPad, Mac): list on the left (340), the chosen countdown on the right.
- **A countdown**: its colour as the page; picture, name, long day, big number, ticker, tap hint, the spoken line, three tiles, real work days, dots, next milestone, and three equal buttons: Share (a picture), Notices on/off, Change.
- **Change / New** (Cancel and Save; Escape and Return on the Mac): name, Count down / Count up, the day, colour, "Choose a picture" (about 100 symbols with a search), "Waiting since", "Days off before the day", notices, "Remove this countdown" (asks first).
- **Settings**: Notices on this device, Days on the app's icon, Sort by day, Bring in from the web app, iCloud state, Safety copies, How it works (with Signs in this app), What's new, the version.

## 5 Notices (Reminding.swift, `Notices.plan`)
- Per device. At 09:00 on each milestone day and on the day; count up: on each milestone and on the anniversary for three years.
- A device holds 64 waiting notices: the nearest 60 are set (30 when the icon number is on, plus one silent notice for each of the next 30 midnights that carries the new number). Everything is set again whenever the data or the day changes or the app comes to the front.
- The day's own notice stays planned until 9 o'clock has passed. A notice coming due while the app is in front is shown.
- The bell on a countdown says "Notices on" only when the countdown's notices AND the device's are on; a tap on "off" switches on what is missing.
- Permission taken away later: both switches go off and the first screen and Settings say so.

## 6 Storage (Store.swift)
- One file `countdown.json` in the app's iCloud Drive container (`iCloud.com.schabbauer.AMSCountDown`, Documents). The device keeps its own full copy (`countdown-local.json`), read first and always written, so the app works without internet.
- Two copies become one record by record: the newest `modifiedAt` wins; removals stay as tombstones; the order has its own stamp, so a new order never undoes a change made elsewhere. Copies iCloud set aside are merged in.
- A device with nothing on it never writes before iCloud has said what exists. While iCloud has not answered, the first screen says so instead of only "No countdown yet".
- A record a version cannot read is kept untouched. A file from a newer version is never written over ("Update this device first").
- A safety copy on the first save of each day; Settings can put one back.

## 7 Bringing in the web app's countdowns (`WebImport`)
Reads the file of "Export my data". Ids become `web-<old id>`; ones already here (also removed ones) are left alone. Pictures map to the closest symbol, colours gold→Gold, sky→Blue, mint→Green, rose→Pink, flame→Orange. Brought-in countdowns carry a fixed old stamp, so the same file on a second device never wins over a later change.

## 8 Signs in this app
The list in `Guide.swift` (`Guide.signs`) is the single source: colour, arrows down/up, party popper, flag, eye, tapping hand, the three dots, bell, bell with a line, number on the icon, share, grey cloud, red triangle. Red means only: not saved, not read, or not allowed.

## 9 Tests
`Core/Tests`: 26 rule tests (counting, work days, milestones, notices, order merge, bringing in, storage safety, guide). `UITests`: open and change a countdown; add one; Settings, guide and What's new.

## 10 Not in 0.1
Menu bar item, widgets, calendar entries, How-it-works pictures (after 31 Dec 2026).

## 11 Notices made safe (0.1.1)
- `Reminding.hand`: reading, removing and adding waiting notices and setting the icon's number run on one serial background queue, never on the main thread. Waiting notices no longer wanted are removed; wanted ones are added under the same id, which replaces. The list of waiting notices is waited for at most 10 seconds; without it nothing is removed, the wanted ones are still added.
- `Reminding.refresh` with a switch on and permission never asked for: the system's question comes once. Allowed: everything is set again. Refused: the switches go off with the usual line. No answer: a line says that notices are not allowed.
- `willPresent` has the completion-handler form, answered on the main thread. A tap on a notice only opens the app, as before.

## 12 The app's link (0.1.2)
`amscountdown://` (project.yml, CFBundleURLTypes) opens the app or brings it to the front, on iPhone, iPad and Mac. Anything after the `//` is ignored: no page is chosen and nothing is changed, so an open page with Save stays as it is. On the Mac the link goes to the window that is already open. AMS Walk Through (0.6.4 and newer) uses it; without an answer it opens the web CountDown.

## Boxes round every field (0.1.3)

Both typed fields (name, days off) use `SeenFieldStyle` (`App/Sources/SeenBox.swift`): a filled box with a thin frame, the same on iPhone, iPad and Mac, day and night. The empty name box says "Name, e.g. Summer holiday".
