import SwiftUI
import Combine
import CountDownCore

@main
struct CountDownApp: App {
    @StateObject private var store = Store()
    @StateObject private var nav = Nav()
    @StateObject private var reminding = Reminding()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store).environmentObject(nav).environmentObject(reminding)
                .modifier(TestLook())
                // amscountdown:// only brings the app to the front, on the page it is on: an open page with Save stays.
                .onOpenURL { _ in }
                #if os(macOS)
                // The link comes to the window that is there; without this the Mac opens a second one.
                .handlesExternalEvents(preferring: ["*"], allowing: ["*"])
                .frame(minWidth: 420, minHeight: 600)
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 980, height: 760)
        // One window: the app keeps one place (which countdown, which page with Save is open) for itself, so a
        // second window would only mirror the first — and an alert could show in the wrong one.
        .commands { CommandGroup(replacing: .newItem) { } }
        #endif
    }
}

/// `-look dark` / `-look light` force the look for pictures (simulators turn dark by themselves after sunset).
struct TestLook: ViewModifier {
    private static let forced: ColorScheme? = {
        let v = LaunchArg.value("-look")
        return v == "dark" ? .dark : v == "light" ? .light : nil
    }()
    func body(content: Content) -> some View { content.preferredColorScheme(TestLook.forced) }
}

/// "Not saved": a change that could not be kept. On the main window and on every page with Save — an alert on
/// the window behind never shows over an open sheet, so each sheet carries its own.
private struct NotSavedAlert: ViewModifier {
    let onSheet: Bool
    @EnvironmentObject private var store: Store
    func body(content: Content) -> some View {
        content.alert("Not saved", isPresented: Binding(get: { store.notSaved != nil && store.sheetsOpen == (onSheet ? 1 : 0) },
                                                         set: { if !$0 { store.notSaved = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(store.notSaved ?? "") }
        .onAppear { if onSheet { store.sheetsOpen += 1 } }
        .onDisappear { if onSheet { store.sheetsOpen = max(0, store.sheetsOpen - 1) } }
    }
}
extension View {
    func notSavedAlert(onSheet: Bool = true) -> some View { modifier(NotSavedAlert(onSheet: onSheet)) }
}

/// The value of a launch argument, written `-open detail` (simulators) or `-open:detail` (the Mac).
/// On the Mac a bare word after an argument is taken for a file to open, and the app then shows no window
/// at all — so Mac pictures use the joined form.
enum LaunchArg {
    static func value(_ name: String) -> String? {
        let a = ProcessInfo.processInfo.arguments
        if let joined = a.first(where: { $0.hasPrefix(name + ":") }) { return String(joined.dropFirst(name.count + 1)) }
        guard let i = a.firstIndex(of: name), i + 1 < a.count else { return nil }
        return a[i + 1]
    }
    static func has(_ name: String) -> Bool { ProcessInfo.processInfo.arguments.contains(name) }
}

/// Every page behind the first one.
enum Route: Hashable {
    case countdown(String)
    case settings, guide, whatsNew, copies
}

/// Every page with Cancel and Save. One at a time, over whatever page is showing.
enum Sheet: Identifiable, Equatable {
    case new
    case edit(String)
    var id: String { "\(self)" }
}

/// Where the app is: the pages on top of the first screen, the countdown shown beside the list on a wide
/// screen, the page with Save that is open — and which day it is.
@MainActor
final class Nav: ObservableObject {
    @Published var path: [Route] = []
    @Published var sheet: Sheet?
    /// The countdown shown beside the list (iPad and Mac).
    @Published var selected: String?
    /// The window is wide enough for the list and a countdown side by side (set by the first screen).
    @Published var wide = false
    /// Today, as a day. Looked at every few seconds, so every number turns over at midnight by itself.
    @Published private(set) var today = Day.today
    /// "Since you last looked": worked out at the start and whenever the day has changed; nil under two days.
    @Published private(set) var sinceLastLook: (gone: Int, work: Int)?
    private var ticking: AnyCancellable?

    init() {
        let test = Store.isDemo || Store.isUITesting
        if test {
            sinceLastLook = LaunchArg.has("-welcome") ? Count.sinceLastLook(lastDay: Day.adding(Day.today, days: -9), today: Day.today) : nil
        } else {
            let d = UserDefaults.standard
            sinceLastLook = Count.sinceLastLook(lastDay: d.string(forKey: "lastLookDay"), today: Day.today)
            d.set(Day.today, forKey: "lastLookDay")
        }
        ticking = Timer.publish(every: 5, on: .main, in: .common).autoconnect().sink { [weak self] _ in self?.lookAtTheDay() }
    }
    func lookAtTheDay() {
        let now = Day.today
        guard now != today else { return }
        let test = Store.isDemo || Store.isUITesting
        // Asleep for days and now back: say what passed. Open over one midnight: the old line goes.
        if !test { sinceLastLook = Count.sinceLastLook(lastDay: today, today: now); UserDefaults.standard.set(now, forKey: "lastLookDay") }
        today = now
    }
    func open(_ r: Route) { path.append(r) }
    /// Shows a countdown: beside the list on a wide screen, on its own page otherwise.
    func show(_ id: String) {
        selected = id
        if wide { path.removeAll { if case .countdown = $0 { return true }; return false } }
        else if path.last != .countdown(id) { path.append(.countdown(id)) }
    }
    func back() { if !path.isEmpty { path.removeLast() } }
    func home() { path = [] }
}

struct RootView: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var nav: Nav
    @EnvironmentObject private var reminding: Reminding
    @Environment(\.scenePhase) private var phase
    @State private var opened = false

    var body: some View {
        NavigationStack(path: $nav.path) {
            HomeScreen()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .countdown(let id): DetailScreen(id: id).inlineTitle()
                    case .settings: SettingsScreen()
                    case .guide: GuideView()
                    case .whatsNew: WhatsNewView()
                    case .copies: SafetyCopiesScreen()
                    }
                }
        }
        .tint(Theme.paint(store.data.live.first?.paint ?? Paint.all[1]))
        .notSavedAlert(onSheet: false)
        .sheet(item: $nav.sheet) { sheet in
            Group {
                switch sheet {
                case .new: EditSheet(id: nil)
                case .edit(let id): EditSheet(id: id)
                }
            }
            .environmentObject(store).environmentObject(nav).environmentObject(reminding)
            .modifier(TestLook())
        }
        .onAppear { store.firstScreenShown(); reminding.follow(store, nav); DispatchQueue.main.async { openForPictures() } }
        .onChange(of: phase) { _, new in
            if new == .active { nav.lookAtTheDay(); store.cameToFront(); reminding.cameToFront() }
            else {
                store.flush()
                if new == .background { store.wentToBack() }
            }
        }
    }

    /// `-open detail|up|here|settings|guide|whatsnew|copies` opens on that page and `-sheet new|edit|picture`
    /// opens that page with Save (pictures and screen tests).
    private func openForPictures() {
        guard !opened else { return }
        opened = true
        guard store.isTestRun else { return }
        let live = store.data.live
        func show(_ c: Countdown?) { if let c { nav.show(c.id) } }
        switch LaunchArg.value("-open") {
        case "detail": show(live.dropFirst().first ?? live.first)
        case "first": show(live.first)
        case "up": show(live.first { $0.knownMode == .up })
        case "settings": nav.path = [.settings]
        case "guide": nav.path = [.settings, .guide]
        case "whatsnew": nav.path = [.settings, .whatsNew]
        case "copies": nav.path = [.settings, .copies]
        default: break
        }
        switch LaunchArg.value("-sheet") {
        case "new": nav.sheet = .new
        case "edit", "picture": if let c = live.dropFirst().first ?? live.first { nav.sheet = .edit(c.id) }
        default: break
        }
    }
}
