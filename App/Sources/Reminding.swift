import Foundation
import SwiftUI
import Combine
import UserNotifications
import CountDownCore

/// Notices and the number on the app's icon. Each is switched on PER DEVICE (Settings), so two devices never
/// both remind. The rules (which notices, on which days) are in CountDownCore's `Notices`; this only hands them
/// to the system. A device holds 64 waiting notices at most: the nearest milestone notices take up to 30 or 60 of
/// them, and with the number on the icon switched on, one silent notice for each of the next 30 midnights
/// keeps that number right while the app is closed.
@MainActor
final class Reminding: ObservableObject {
    @Published private(set) var noticesOn: Bool
    @Published private(set) var badgeOn: Bool
    /// Why a switch could not be turned on, in plain words; nil when all is well.
    @Published var problem: String?
    /// The offer on the first screen to switch notices on was answered "Not now".
    @Published private(set) var offerClosed: Bool

    private let defaults: UserDefaults
    private let off: Bool
    private var watching: AnyCancellable?
    private weak var store: Store?
    private weak var nav: Nav?
    static let badgeDays = 30
    private let shower = NoticeShower()

    init() {
        off = Store.isDemo || Store.isUITesting
        defaults = off ? (UserDefaults(suiteName: "AMSCountDown-Test-Reminding") ?? .standard) : .standard
        if off { defaults.removePersistentDomain(forName: "AMSCountDown-Test-Reminding") }
        noticesOn = defaults.bool(forKey: "noticesOn")
        badgeOn = defaults.bool(forKey: "badgeOn")
        offerClosed = defaults.bool(forKey: "noticeOfferClosed")
        if off, LaunchArg.has("-noticesOn") { noticesOn = true; badgeOn = true }
        if off, !LaunchArg.has("-offer") { offerClosed = true }
        if !off { UNUserNotificationCenter.current().delegate = shower }
    }

    /// Follows the store and the day: whenever the data or the day changes, everything is set again.
    func follow(_ store: Store, _ nav: Nav) {
        guard watching == nil else { return }
        self.store = store; self.nav = nav
        watching = store.$data.removeDuplicates().map { _ in () }
            .merge(with: store.$fileState.removeDuplicates().map { _ in () })
            .merge(with: nav.$today.removeDuplicates().map { _ in () })
            .debounce(for: .seconds(1), scheduler: DispatchQueue.main)
            .sink { [weak self] in Task { @MainActor in self?.refresh() } }
    }
    func cameToFront() { refresh() }
    func closeOffer() { problem = nil; offerClosed = true; defaults.set(true, forKey: "noticeOfferClosed") }

    private func allowed(_ what: String) async -> Bool {
        let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        if !granted {
            problem = "\(what) not allowed for AMS CountDown on this \(Device.word). Allow notifications for it in the \(Device.word)'s Settings, then switch this on again."
        }
        return granted
    }

    func setNotices(_ on: Bool) async {
        problem = nil
        guard !off else { noticesOn = on; if on { closeOffer() }; return }
        if on, !(await allowed("Notices are")) {
            if noticesOn { noticesOn = false; defaults.set(false, forKey: "noticesOn"); refresh() }
            return
        }
        noticesOn = on
        defaults.set(on, forKey: "noticesOn")
        if on { closeOffer() }
        refresh()
    }

    func setBadge(_ on: Bool) async {
        problem = nil
        guard !off else { badgeOn = on; return }
        if on, !(await allowed("A number on the icon is")) { return }
        badgeOn = on
        defaults.set(on, forKey: "badgeOn")
        refresh()
    }

    /// The number the icon shows on a day: the days of the first countdown (0 = no number).
    static func badgeNumber(_ data: CountDownData, on day: String) -> Int {
        guard let first = data.live.first else { return 0 }
        switch Count.phase(first, today: day) {
        case .waiting(let left): return left
        case .counting(let since): return since
        case .arrived: return 0
        }
    }

    /// Sets the waiting notices and the icon's number to what the data says now.
    func refresh() {
        guard !off, let store, store.hasReadSharedFile || store.fileState == .ready else { return }
        let data = store.data
        // Nothing here yet and iCloud silent: the notices that wait stay as they are.
        if data.live.isEmpty, !store.cloudAnswered { return }
        let today = Day.today
        let center = UNUserNotificationCenter.current()
        guard noticesOn || badgeOn else {
            center.removeAllPendingNotificationRequests()
            center.setBadgeCount(0) { _ in }
            return
        }
        // Allowed once, taken away later in the device's Settings: the switches say so instead of staying on for nothing.
        Task { @MainActor [weak self] in
            let status = await center.notificationSettings().authorizationStatus
            if status == .authorized, self?.problem != nil { self?.problem = nil }
            guard let self, status == .denied, self.noticesOn || self.badgeOn else { return }
            self.noticesOn = false; self.badgeOn = false
            self.defaults.set(false, forKey: "noticesOn"); self.defaults.set(false, forKey: "badgeOn")
            self.problem = "Notifications are no longer allowed for AMS CountDown on this \(Device.word), so notices and the number on the icon are switched off here. Allow them in the \(Device.word)'s Settings, then switch them on again."
        }
        center.removeAllPendingNotificationRequests()
        let cal = Calendar.current
        func add(_ id: String, day: String, hour: Int, second: Int, _ fill: (UNMutableNotificationContent) -> Void) {
            guard let d = Day.date(day) else { return }
            var at = cal.dateComponents([.year, .month, .day], from: d)
            at.hour = hour; at.second = second
            guard let when = cal.date(from: at), when > Date() else { return }
            let content = UNMutableNotificationContent()
            fill(content)
            center.add(UNNotificationRequest(identifier: id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: at, repeats: false))) { [weak self] error in
                guard error != nil else { return }
                Task { @MainActor in self?.problem = "A notice could not be set on this \(Device.word)." }
            }
        }
        if noticesOn {
            let plan = Notices.plan(data, today: today)
            for n in plan.prefix(badgeOn ? Notices.most - Reminding.badgeDays : Notices.most) {
                add(n.id, day: n.day, hour: 9, second: 0) { c in
                    c.title = n.title; c.body = n.body; c.sound = .default
                    if self.badgeOn { c.badge = NSNumber(value: Reminding.badgeNumber(data, on: n.day)) }
                }
            }
        }
        if badgeOn {
            center.setBadgeCount(Reminding.badgeNumber(data, on: today)) { _ in }
            // A silent notice just after each of the next midnights carries the new number.
            for i in 1...Reminding.badgeDays {
                guard let day = Day.adding(today, days: i) else { continue }
                add("badge-\(day)", day: day, hour: 0, second: 5) { c in c.badge = NSNumber(value: Reminding.badgeNumber(data, on: day)) }
            }
        } else {
            center.setBadgeCount(0) { _ in }
        }
    }
}

/// A notice that comes due while the app is in front is still shown (the Mac window is often open).
final class NoticeShower: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        notification.request.content.title.isEmpty ? [.badge] : [.banner, .list, .sound, .badge]
    }
}
