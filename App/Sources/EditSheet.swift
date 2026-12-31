import SwiftUI
import CountDownCore

/// A new countdown, or one being changed: name, day, colour, picture. Cancel and Save.
struct EditSheet: View {
    let id: String?
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var nav: Nav
    @EnvironmentObject private var reminding: Reminding
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var loaded = false
    @State private var name = ""
    @State private var day = Date()
    @State private var mode = Mode.down
    @State private var colour = 0
    /// A hundred years either way: a mistyped year can never make the app count for minutes.
    static let span: ClosedRange<Date> = (Calendar.current.date(byAdding: .year, value: -100, to: Date()) ?? Date())...(Calendar.current.date(byAdding: .year, value: 100, to: Date()) ?? Date())
    @State private var symbol = "hourglass"
    @State private var vacation = ""
    @State private var start = Date()
    @State private var notify = true
    @State private var picking = false
    @State private var askRemove = false

    private var tint: Color { Theme.paint(Paint.at(colour)) }
    private var isWaiting: Bool { Day.text(day) > nav.today }

    var body: some View {
        NavigationStack {
            Page(maxWidth: 560) {
                Card(wash: tint) {
                    HStack(spacing: 8) {
                        Button { picking = true } label: { IconBadge(symbol: symbol, colour: tint, size: 46) }
                            .buttonStyle(.plain).accessibilityIdentifier("edit-symbol")
                        TextField("Name, e.g. Summer holiday", text: $name).font(.title3.weight(.semibold)).textFieldStyle(.seen)
                            .accessibilityIdentifier("edit-name")
                    }
                }
                HStack(spacing: Theme.gap) {
                    ForEach(Mode.allCases) { m in
                        ChoiceButton(title: m.title, symbol: m.symbol, chosen: mode == m, colour: tint, id: "edit-mode-\(m.rawValue)") { mode = m }
                    }
                }
                Text(mode == .down ? "Counts the days to a day ahead." : "Counts the days since a day that has been.")
                    .font(.footnote).foregroundStyle(.secondary).padding(.leading, 4)
                Card {
                    row("calendar", mode == .down ? "The day" : "Since") {
                        DatePicker("", selection: $day, in: EditSheet.span, displayedComponents: .date).labelsHidden().accessibilityIdentifier("edit-day")
                    }
                }
                PartHeading(text: "Colour", colour: tint).padding(.top, 4).padding(.leading, 4)
                Card {
                    HStack(spacing: 0) {
                        ForEach(Paint.all) { p in
                            Button { colour = p.id } label: {
                                Circle().fill(Theme.paint(p)).frame(width: 30, height: 30)
                                    .overlay(Circle().strokeBorder(.white, lineWidth: colour == p.id ? 3 : 0).padding(3))
                                    .overlay(Circle().strokeBorder(Theme.paint(p), lineWidth: colour == p.id ? 2 : 0))
                                    .frame(maxWidth: .infinity, minHeight: 38)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(p.name).accessibilityAddTraits(colour == p.id ? .isSelected : [])
                            .accessibilityIdentifier("edit-colour-\(p.id)")
                        }
                    }
                }
                Button { picking = true } label: { Label("Choose a picture", systemImage: "photo.on.rectangle.angled") }
                    .buttonStyle(TintButtonStyle(colour: tint)).accessibilityIdentifier("edit-picture")
                if mode == .down && isWaiting {
                    PartHeading(text: "The wait", colour: Theme.work).padding(.top, 4).padding(.leading, 4)
                    Card {
                        VStack(spacing: Theme.gap) {
                            row("flag.checkered", "Waiting since", colour: Theme.work) {
                                DatePicker("", selection: $start, in: EditSheet.span.lowerBound...Date(), displayedComponents: .date).labelsHidden().accessibilityIdentifier("edit-start")
                            }
                            Divider()
                            row("beach.umbrella.fill", "Days off before the day", colour: Theme.work) {
                                TextField("0", text: $vacation).numberPad().multilineTextAlignment(.trailing).frame(width: 70)
                                    .textFieldStyle(.seen).accessibilityIdentifier("edit-vacation")
                            }
                        }
                    }
                    Text("The dots and the per cent count from \"Waiting since\". Days off are taken from the work days.")
                        .font(.footnote).foregroundStyle(.secondary).padding(.horizontal, 4).fixedSize(horizontal: false, vertical: true)
                }
                Card {
                    row("bell.fill", "Notices at milestones and on the day", colour: Theme.reminders) {
                        Toggle("", isOn: $notify).labelsHidden().toggleStyle(.switch).tint(Theme.reminders).accessibilityIdentifier("edit-notify")
                    }
                }
                if notify, !reminding.noticesOn {
                    Text("Notices are off on this \(Device.word). Switch them on in Settings, or with the bell on the countdown.")
                        .font(.footnote).foregroundStyle(.secondary).padding(.horizontal, 4).fixedSize(horizontal: false, vertical: true)
                }
                if id != nil {
                    Button { askRemove = true } label: { Label("Remove this countdown", systemImage: "trash.fill") }
                        .buttonStyle(TintButtonStyle(colour: Theme.storage)).padding(.top, 8).accessibilityIdentifier("edit-remove")
                }
            }
            .navigationTitle(id == nil ? "New countdown" : "Change")
            .inlineTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction).accessibilityIdentifier("edit-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.fontWeight(.bold).keyboardShortcut(.defaultAction).macProminent().accessibilityIdentifier("edit-save")
                }
            }
            .navigationDestination(isPresented: $picking) { SymbolPicker(symbol: $symbol, colour: tint) }
            .confirmationDialog("Remove this countdown?", isPresented: $askRemove, titleVisibility: .visible) {
                Button("Remove", role: .destructive) { if let id, store.removeCountdown(id) { dismiss() } }
                Button("Cancel", role: .cancel) {}
            } message: { Text("It goes from all your devices. A safety copy from an earlier day may still have it.") }
            .screenID("edit-screen")
        }
        .tint(tint)
        .macSheet(width: 600, height: 660)
        .notSavedAlert()
        .onAppear(perform: load)
    }

    private func row<Content: View>(_ symbol: String, _ title: String, colour: Color? = nil, @ViewBuilder _ content: () -> Content) -> some View {
        HStack(spacing: 8) {
            IconBadge(symbol: symbol, colour: colour ?? tint, size: 34)
            Text(title).font(.body.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            content()
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let id, let c = store.data.countdown(id) {
            name = c.name; mode = c.knownMode; colour = c.paint.id; symbol = c.symbol; notify = c.notify
            day = Day.date(c.day) ?? Date(); start = Day.date(c.startDay) ?? Date()
            vacation = c.vacation > 0 ? String(c.vacation) : ""
        } else {
            colour = Count.freeColour(in: store.data)
            day = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
        }
        if store.isTestRun, LaunchArg.value("-sheet") == "picture" { picking = true }
    }

    private func save() {
        Keyboard.endEditing()
        let dayText = Day.text(day)
        var c = id.flatMap { store.data.countdown($0) } ?? Countdown(day: dayText)
        c.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        c.day = dayText; c.mode = mode.rawValue; c.colour = colour; c.symbol = symbol; c.notify = notify
        let days = Int(vacation.trimmingCharacters(in: .whitespaces)) ?? 0
        c.vacation = min(max(days, Countdown.vacationRange.lowerBound), Countdown.vacationRange.upperBound)
        // The wait cannot begin after today or on the day itself.
        let startText = min(Day.text(start), nav.today)
        c.startDay = startText < dayText ? startText : nav.today
        if store.saveCountdown(c) {
            if id == nil { nav.selected = c.id }
            dismiss()
        }
    }
}

/// About a hundred of Apple's symbols, with a search.
struct SymbolPicker: View {
    @Binding var symbol: String
    var colour: Color
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var search = ""

    var body: some View {
        let found = Symbols.search(search)
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 74), spacing: Theme.gap)], spacing: Theme.gap) {
                ForEach(found) { e in
                    Button { symbol = e.symbol; dismiss() } label: {
                        VStack(spacing: 2) {
                            Image(systemName: e.symbol).font(.system(size: 26, weight: .semibold)).frame(height: 32)
                                .foregroundStyle(symbol == e.symbol ? Color.white : Theme.ink(colour, scheme))
                            Text(e.label).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                                .foregroundStyle(symbol == e.symbol ? Color.white : Color.primary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 62)
                        .background(symbol == e.symbol ? colour : Theme.wash(colour, scheme), in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("symbol-\(e.symbol)")
                    .accessibilityAddTraits(symbol == e.symbol ? .isSelected : [])
                }
            }
            .padding(Theme.edge)
            if found.isEmpty {
                Text("No picture for \"\(search)\". Try another word.").font(.subheadline).foregroundStyle(.secondary).padding()
            }
        }
        .background(Theme.page)
        .searchable(text: $search, prompt: "Search: trip, birthday, house …")
        .navigationTitle("Picture")
        .inlineTitle()
        .screenID("symbol-screen")
    }
}
