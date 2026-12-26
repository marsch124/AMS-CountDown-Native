import SwiftUI
import CountDownCore

/// The first screen: every countdown as a card in its own colour. On a wide screen (iPad, Mac) the chosen
/// countdown shows beside the list.
struct HomeScreen: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var nav: Nav
    @EnvironmentObject private var reminding: Reminding
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 700
            HStack(spacing: 0) {
                list.frame(width: wide ? 340 : nil)
                if wide {
                    Divider()
                    if let id = shownID {
                        DetailScreen(id: id).id(id)
                    } else {
                        Theme.page.ignoresSafeArea()
                    }
                }
            }
            .onAppear { setWide(wide) }
            .onChange(of: wide) { _, new in setWide(new) }
        }
        .navigationTitle("CountDown")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { nav.open(.settings) } label: { Label("Settings", systemImage: "gearshape") }
                    .accessibilityIdentifier("home-settings")
            }
        }
        .screenID("home-screen")
    }

    /// The countdown beside the list: the chosen one, else the first.
    private var shownID: String? {
        if let s = nav.selected, store.data.countdown(s) != nil { return s }
        return store.data.live.first?.id
    }
    private func setWide(_ wide: Bool) {
        nav.wide = wide
        if wide { nav.path.removeAll { if case .countdown = $0 { return true }; return false } }
    }

    private var list: some View {
        let live = store.data.live
        return List {
            Group {
                StorageNotices()
                welcome
                offer
                if reminding.offerClosed, let problem = reminding.problem { NoticeCard(text: problem, alarm: true, id: "notice-reminders") }
                if live.isEmpty { empty }
            }
            .listRowInsets(EdgeInsets(top: 3, leading: Theme.edge, bottom: 3, trailing: Theme.edge))
            .listRowSeparator(.hidden).listRowBackground(Color.clear)
            .moveDisabled(true)
            ForEach(live) { c in
                CountdownCard(countdown: c, today: nav.today, chosen: nav.wide && shownID == c.id) { nav.show(c.id) }
                    .listRowInsets(EdgeInsets(top: 3, leading: Theme.edge, bottom: 3, trailing: Theme.edge))
                    .listRowSeparator(.hidden).listRowBackground(Color.clear)
            }
            .onMove { from, to in
                var ids = live.map(\.id)
                ids.move(fromOffsets: from, toOffset: to)
                store.reorder(ids)
            }
            if live.count > 1 {
                Label("Hold a card and drag it to change the order.", systemImage: "hand.draw.fill")
                    .font(.footnote).foregroundStyle(.secondary)
                    .listRowInsets(EdgeInsets(top: 2, leading: Theme.edge + 4, bottom: 2, trailing: Theme.edge))
                    .listRowSeparator(.hidden).listRowBackground(Color.clear).moveDisabled(true)
                    .accessibilityIdentifier("home-drag-hint")
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Theme.page)
        .environment(\.defaultMinListRowHeight, 10)
        .safeAreaInset(edge: .bottom) {
            Button { nav.sheet = .new } label: { Label("Add a countdown", systemImage: "plus") }
                .buttonStyle(MainButtonStyle(colour: Theme.paint(Paint.at(Count.freeColour(in: store.data)))))
                .padding(.horizontal, Theme.edge).padding(.vertical, 6)
                .background(.bar)
                .accessibilityIdentifier("home-add")
        }
    }

    /// Nothing yet: a new device still waiting for iCloud never says "nothing here" (that would invite a second copy).
    @ViewBuilder private var empty: some View {
        if store.fileState == .looking || store.fileState == .waiting {
            Card {
                HStack(spacing: 8) {
                    IconBadge(symbol: "icloud.fill", colour: Theme.storage, size: 40)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Looking for your countdowns in iCloud …").font(.title3.weight(.bold))
                        Text("They show here as soon as iCloud answers.")
                            .font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .accessibilityIdentifier("home-looking")
        } else {
            Card(wash: Theme.paint(Paint.all[0])) {
                HStack(spacing: 8) {
                    IconBadge(symbol: "hourglass", colour: Theme.paint(Paint.all[0]), size: 40)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("No countdown yet").font(.title3.weight(.bold))
                        Text(store.cloudAnswered ? "Add a day you are waiting for, or a day to count up from."
                             : "iCloud has not answered yet. Countdowns from your other devices show here by themselves — no need to add them again.")
                            .font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .accessibilityIdentifier("home-empty")
        }
    }

    /// "Since you last looked", after two days or more away.
    @ViewBuilder private var welcome: some View {
        if let s = nav.sinceLastLook {
            let first = store.data.live.first { if case .waiting = Count.phase($0, today: nav.today) { return true }; return false }
            Card(wash: Theme.work) {
                HStack(alignment: .top, spacing: 8) {
                    IconBadge(symbol: "eye.fill", colour: Theme.work, size: 30)
                    Text(welcomeLine(s, first)).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("home-welcome")
        }
    }
    private func welcomeLine(_ s: (gone: Int, work: Int), _ first: Countdown?) -> String {
        var line = "Since you last looked: \(Count.grouped(s.gone)) days gone, \(Count.grouped(s.work)) of them work days."
        if let first, case .waiting(let left) = Count.phase(first, today: nav.today) {
            line += " \(Count.grouped(left)) \(left == 1 ? "day" : "days") to go on \(first.title)."
        }
        return line
    }

    /// Once: the offer to switch notices on, as soon as there is a countdown.
    @ViewBuilder private var offer: some View {
        if !reminding.noticesOn, !reminding.offerClosed, !store.data.live.isEmpty {
            Card(wash: Theme.reminders) {
                VStack(alignment: .leading, spacing: Theme.gap) {
                    HStack(spacing: 8) {
                        IconBadge(symbol: "bell.fill", colour: Theme.reminders, size: 34)
                        Text("Get a notice on this \(Device.word) at each milestone and on the day?").font(.subheadline.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    HStack(spacing: Theme.gap) {
                        Button { reminding.closeOffer() } label: { Text("Not now") }
                            .buttonStyle(TintButtonStyle(colour: Theme.reminders, height: 50)).accessibilityIdentifier("home-notices-no")
                        Button { Task { await reminding.setNotices(true) } } label: { Text("Switch on") }
                            .buttonStyle(MainButtonStyle(colour: Theme.reminders)).accessibilityIdentifier("home-notices-yes")
                    }
                    if let problem = reminding.problem { Text(problem).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
                }
            }
            .accessibilityIdentifier("home-notices-offer")
        }
    }
}

/// One countdown as a card: its picture, its name, its day, and the days in big numbers.
struct CountdownCard: View {
    var countdown: Countdown
    var today: String
    var chosen: Bool
    var action: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let colour = Theme.paint(countdown.paint)
        let phase = Count.phase(countdown, today: today)
        let card =
            HStack(spacing: 10) {
                IconBadge(symbol: countdown.symbol, colour: colour, size: 46)
                VStack(alignment: .leading, spacing: 0) {
                    Text(countdown.title).font(.headline).foregroundStyle(.primary).lineLimit(2)
                    Text(niceDay(countdown.day)).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 6)
                VStack(alignment: .trailing, spacing: -2) {
                    switch phase {
                    case .arrived(let since):
                        Image(systemName: "party.popper.fill").font(.system(size: 26, weight: .bold)).foregroundStyle(Theme.ink(colour, scheme))
                        Text(since == 0 ? "TODAY" : "IT'S HERE").font(.caption.weight(.bold)).foregroundStyle(Theme.ink(colour, scheme))
                    default:
                        let big = Count.big(countdown, unit: .days, today: today)
                        Text(big.number).font(.system(size: 34, weight: .heavy, design: .rounded)).monospacedDigit()
                            .foregroundStyle(Theme.ink(colour, scheme)).lineLimit(1).minimumScaleFactor(0.6)
                        Text(big.label).font(.caption.weight(.bold)).foregroundStyle(Theme.ink(colour, scheme))
                    }
                }
            }
            .padding(.horizontal, 10).padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.wash(colour, scheme), in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous).strokeBorder(colour, lineWidth: chosen ? 2.5 : 0))
            .contentShape(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
        // On the Mac a button would swallow the press that starts a drag, so the card takes the click itself.
        Group {
            #if os(macOS)
            card.onTapGesture(perform: action).accessibilityAddTraits(.isButton)
            #else
            Button(action: action) { card }.buttonStyle(.plain)
            #endif
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("home-card-\(countdown.id)")
    }
}

/// What needs saying about saving and iCloud, on top of a page; nothing when all is well.
struct StorageNotices: View {
    @EnvironmentObject private var store: Store
    var body: some View {
        if let line = store.localProblem { NoticeCard(text: line, alarm: true, id: "notice-local") }
        if let line = store.saveProblem { NoticeCard(text: "Not sent to iCloud yet: \(line) It is saved on this \(Device.word).", alarm: true, id: "notice-save") }
        if store.ownCopyUnreadable { NoticeCard(text: "What this \(Device.word) kept for itself could not be read and was set aside. What was typed without iCloud may be missing.", alarm: true, id: "notice-own") }
        if let line = store.storageNotice {
            NoticeCard(text: line, alarm: store.fileState == .damaged, id: "notice-storage")
            if store.fileState == .looking {
                Button { store.startWithoutWaiting() } label: { Text("Start without waiting") }
                    .buttonStyle(TintButtonStyle(colour: Theme.storage)).accessibilityIdentifier("notice-start")
            }
            if store.fileState == .damaged {
                Button { store.keepThisDevice() } label: { Text("Go on with what this \(Device.word) has") }
                    .buttonStyle(TintButtonStyle(colour: Theme.storage)).accessibilityIdentifier("notice-keep")
            }
        }
    }
}
