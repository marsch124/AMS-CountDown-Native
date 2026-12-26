import Foundation

// Everything AMS CountDown stores. One file in iCloud (`countdown.json`), merged record by record.
// 🚨 A new stored field anywhere in here: raise `CountDownData.currentFormat` by one in the same version.
// 🚨 Nothing real ever lives in this repository: every example, test and picture uses invented values.

/// What every record carries.
public struct Meta: Codable, Equatable, Sendable {
    public var createdAt: Date
    public var modifiedAt: Date
    /// Removed records stay as a tombstone so the removal reaches the other devices.
    public var deletedAt: Date?
    public init(now: Date = .stamp) { createdAt = now; modifiedAt = now; deletedAt = nil }
    enum CodingKeys: String, CodingKey { case createdAt, modifiedAt, deletedAt }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        createdAt = try c.get(.createdAt, Date(timeIntervalSince1970: 0))
        modifiedAt = try c.get(.modifiedAt, createdAt)
        deletedAt = try c.opt(.deletedAt)
    }
    public mutating func touch(_ now: Date = .stamp) { modifiedAt = now }
}

/// Counting down to a day, or up since a day.
public enum Mode: String, CaseIterable, Identifiable, Sendable {
    case down, up
    public var id: String { rawValue }
    public var title: String { self == .down ? "Count down" : "Count up" }
    public var symbol: String { self == .down ? "arrow.down.right" : "arrow.up.right" }
}

/// A colour a countdown can have: a strong colour, and the two ends of its page's wash.
/// Never red or coral (alarms only), never teal.
public struct Paint: Sendable, Equatable, Identifiable {
    public let id: Int
    public let name: String
    /// The strong colour by day, and the brighter one at night.
    public let hex: String
    public let night: String
    /// The page behind a countdown: from the top-left to the bottom-right.
    public let top: String
    public let bottom: String

    public static let all: [Paint] = [
        Paint(id: 0, name: "Gold", hex: "B8860B", night: "E6B93C", top: "F2B632", bottom: "D97A0B"),
        Paint(id: 1, name: "Blue", hex: "2563EB", night: "5B8DEF", top: "4AA3F5", bottom: "3D4FD6"),
        Paint(id: 2, name: "Green", hex: "1F9D55", night: "2FB868", top: "3CC46E", bottom: "14803F"),
        Paint(id: 3, name: "Pink", hex: "C2337E", night: "E866A8", top: "F075B0", bottom: "C02C78"),
        Paint(id: 4, name: "Orange", hex: "D9660A", night: "F28B30", top: "F5A23A", bottom: "D2590C"),
        Paint(id: 5, name: "Violet", hex: "7C3AED", night: "9F75F5", top: "A27BF7", bottom: "6A2FD6"),
        Paint(id: 6, name: "Indigo", hex: "4F46E5", night: "818CF8", top: "7C83F7", bottom: "3F37C9"),
        Paint(id: 7, name: "Brown", hex: "8B5E34", night: "C08A5A", top: "B98A5E", bottom: "7A4F28"),
    ]
    public static func at(_ i: Int) -> Paint { all[((i % all.count) + all.count) % all.count] }
}

/// One countdown: a name, a day, and how it looks.
public struct Countdown: Record, Sendable {
    public static let kindName = "Countdown"
    public static let vacationRange = 0...400
    public var id: String
    public var meta: Meta
    public var name: String
    /// An SF Symbol name.
    public var symbol: String
    /// Which of `Paint.all`.
    public var colour: Int
    /// The big day ("2028-07-01").
    public var day: String
    /// A `Mode` raw value.
    public var mode: String
    /// Days off he will take before the day; taken from the work days. 0 = none.
    public var vacation: Int
    /// The day the waiting began ("how much of the wait is behind you" counts from here).
    public var startDay: String
    /// The order on the first screen.
    public var order: Int
    /// Notices for this countdown's milestones and its day (when notices are on for the device).
    public var notify: Bool
    /// When the order was last changed (its own stamp, apart from the record's).
    public var orderAt: Date?

    public init(id: String = newID("count"), name: String = "", symbol: String = "hourglass", colour: Int = 0, day: String, mode: Mode = .down,
                vacation: Int = 0, startDay: String? = nil, order: Int = 0, notify: Bool = true, now: Date = .stamp) {
        self.id = id; meta = Meta(now: now); self.name = name; self.symbol = symbol; self.colour = colour; self.day = day
        self.mode = mode.rawValue; self.vacation = vacation; self.startDay = startDay ?? Day.text(now); self.order = order; self.notify = notify
    }
    enum CodingKeys: String, CodingKey { case id, meta, name, symbol, colour, day, mode, vacation, startDay, order, notify, orderAt }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        meta = try c.get(.meta, Meta(now: Date(timeIntervalSince1970: 0)))
        name = try c.get(.name, ""); symbol = try c.get(.symbol, "hourglass"); colour = try c.get(.colour, 0)
        day = try c.decode(String.self, forKey: .day)
        mode = try c.get(.mode, Mode.down.rawValue); vacation = try c.get(.vacation, 0)
        startDay = try c.get(.startDay, Day.text(meta.createdAt)); order = try c.get(.order, 0); notify = try c.get(.notify, true)
        orderAt = (try? c.decodeIfPresent(Date.self, forKey: .orderAt)) ?? nil
    }
    public var knownMode: Mode { Mode(rawValue: mode) ?? .down }
    public var paint: Paint { Paint.at(colour) }
    public var title: String {
        let own = name.trimmingCharacters(in: .whitespaces)
        return own.isEmpty ? "Countdown" : own
    }
}

// MARK: - The whole file

public struct CountDownData: Codable, Equatable, Sendable {
    public static let currentFormat = 1
    public var format: Int
    public var countdowns: [Countdown]
    /// Records this version could not read, kept exactly as they were in the file and written back untouched.
    public var unreadableCountdowns: [JSONValue]

    public init(countdowns: [Countdown] = []) {
        format = CountDownData.currentFormat
        self.countdowns = countdowns
        unreadableCountdowns = []
    }
    enum CodingKeys: String, CodingKey { case format, countdowns }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        format = try c.get(.format, 1)
        let a: (items: [Countdown], unreadable: [JSONValue]) = try c.lossy(.countdowns)
        countdowns = a.items; unreadableCountdowns = a.unreadable
    }
    public func encode(to e: Encoder) throws {
        var c = e.container(keyedBy: CodingKeys.self)
        try c.encode(max(format, CountDownData.currentFormat), forKey: .format)
        var a = c.nestedUnkeyedContainer(forKey: .countdowns)
        for x in countdowns { try a.encode(x) }; for x in unreadableCountdowns { try a.encode(x) }
    }

    /// A file written by a newer version of the app: this version shows it but never writes over it.
    public var isFromNewerVersion: Bool { format > CountDownData.currentFormat }

    /// In his order, then by day.
    public var live: [Countdown] {
        countdowns.filter { !$0.isRemoved }.sorted { ($0.order, $0.day, $0.id) < ($1.order, $1.day, $1.id) }
    }
    public func countdown(_ id: String) -> Countdown? { countdowns.first { $0.id == id && !$0.isRemoved } }

    /// Two copies of the file become one: the newest change of each record wins.
    public static func merged(_ a: CountDownData, _ b: CountDownData) -> CountDownData {
        var out = a
        out.format = max(a.format, b.format)
        // The place in the list has its own stamp: the newest ORDER wins, whichever copy won the rest.
        out.countdowns = mergeRecords(a.countdowns, b.countdowns) { winner, other in
            guard (other.orderAt ?? .distantPast) > (winner.orderAt ?? .distantPast) else { return winner }
            var w = winner; w.order = other.order; w.orderAt = other.orderAt
            return w
        }
        var kept: [JSONValue] = []
        for v in a.unreadableCountdowns + b.unreadableCountdowns where !kept.contains(v) { kept.append(v) }
        out.unreadableCountdowns = kept
        return out
    }
}
