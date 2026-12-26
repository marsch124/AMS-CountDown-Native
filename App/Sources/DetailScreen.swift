import SwiftUI
import CoreTransferable
import UniformTypeIdentifiers
import CountDownCore

/// One countdown on a page filled with its colour: the big number, the facts below it, the wait as dots.
struct DetailScreen: View {
    let id: String
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var nav: Nav
    @EnvironmentObject private var reminding: Reminding
    @State private var unit = 0
    /// The milestone just passed; shown with confetti for a few seconds.
    @State private var milestone: String?

    var body: some View {
        if let c = store.data.countdown(id) {
            let phase = Count.phase(c, today: nav.today)
            ZStack {
                Theme.gradient(c.paint).ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 6) {
                        header(c)
                        switch phase {
                        case .waiting(let left): waiting(c, left: left)
                        case .counting(let since): counting(c, since: since)
                        case .arrived(let since): arrived(since)
                        }
                        buttons(c)
                        if let problem = reminding.problem {
                            Text(problem).font(.footnote.weight(.semibold)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("detail-notices-problem")
                        }
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.top, 6).padding(.bottom, 14)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                }
                if let milestone { Confetti(text: milestone).allowsHitTesting(false).transition(.opacity) }
            }
            #if os(iOS)
            .navigationTitle("")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(.hidden, for: .navigationBar)
            #endif
            .screenID("detail-screen")
            .onAppear { unit = 0; look(c) }
            .onChange(of: nav.today) { _, _ in look(c) }
        } else {
            // Removed (here or on another device) while it was open.
            Theme.page.ignoresSafeArea().onAppear { if nav.path.last == .countdown(id) { nav.back() } }
        }
    }

    // MARK: Parts

    private func header(_ c: Countdown) -> some View {
        VStack(spacing: 2) {
            Image(systemName: c.symbol).font(.system(size: 38, weight: .semibold))
                .frame(width: 76, height: 76)
                .background(.white.opacity(0.22), in: Circle())
                .accessibilityHidden(true)
            Text(c.title).font(.title2.weight(.bold)).multilineTextAlignment(.center).accessibilityIdentifier("detail-name")
            Text(longDay(c.day)).font(.subheadline.weight(.medium)).opacity(0.9).accessibilityIdentifier("detail-day")
        }
    }

    /// The big number; a tap turns it into the next unit.
    private func bigNumber(_ c: Countdown, _ phase: Count.Phase) -> some View {
        let units = Count.units(phase)
        let big = Count.big(c, unit: units[unit % units.count], today: nav.today)
        return Button { unit = (unit + 1) % units.count } label: {
            VStack(spacing: -4) {
                Text(big.number).font(.system(size: 104, weight: .heavy, design: .rounded)).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.4)
                    .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
                    .accessibilityIdentifier("detail-number")
                Text(big.label).font(.headline.weight(.heavy)).tracking(1.2).accessibilityIdentifier("detail-label")
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("detail-big")
    }
    private func tapHint(_ words: String) -> some View {
        Label(words, systemImage: "hand.tap.fill").font(.footnote.weight(.medium)).opacity(0.85)
            .accessibilityIdentifier("detail-tap-hint")
    }

    @ViewBuilder private func waiting(_ c: Countdown, left: Int) -> some View {
        let ww = Count.workAndWeekends(after: nav.today, before: c.day)
        let wait = Count.wait(c, today: nav.today)
        bigNumber(c, .waiting(left: left))
        if [0, 1].contains(unit % 4) {
            TimelineView(.periodic(from: .now, by: 1)) { t in
                Text(untilMidnight(t.date)).font(.body.weight(.semibold)).monospacedDigit()
            }
            .accessibilityIdentifier("detail-ticker")
        }
        tapHint("Tap the number: sleeps, weeks, per cent")
        // The same span as the big number: tomorrow up to the day.
        if left > 0 { pill(Count.spoken(from: Day.adding(nav.today, days: 1) ?? nav.today, to: c.day)).accessibilityIdentifier("detail-spoken") }
        HStack(spacing: 6) {
            fact("calendar", Count.grouped(left / 7), left / 7 == 1 ? "full week" : "full weeks", "detail-weeks")
            fact("briefcase.fill", Count.grouped(ww.work), ww.work == 1 ? "work day" : "work days", "detail-work")
            fact("sofa.fill", Count.grouped(ww.weekends), ww.weekends == 1 ? "weekend" : "weekends", "detail-weekends")
        }
        if c.vacation > 0 {
            pill("only \(Count.grouped(max(0, ww.work - c.vacation))) real work \(max(0, ww.work - c.vacation) == 1 ? "day" : "days") (\(c.vacation) \(c.vacation == 1 ? "day" : "days") off taken away)")
                .accessibilityIdentifier("detail-real-work")
        }
        Dots(total: wait.dots, passed: wait.passed).padding(.top, 6)
        Text("\(Count.grouped(wait.passed)) of \(Count.grouped(wait.dots)) \(wait.inMonths ? "months" : "weeks") behind you · \(String(format: "%.1f", wait.percent))%")
            .font(.footnote.weight(.medium)).opacity(0.9).accessibilityIdentifier("detail-wait")
        nextLine(c)
    }

    @ViewBuilder private func counting(_ c: Countdown, since: Int) -> some View {
        bigNumber(c, .counting(since: since))
        tapHint("Tap the number: weeks, months")
        pill(Count.spoken(from: c.day, to: nav.today)).accessibilityIdentifier("detail-spoken")
        HStack(spacing: 6) {
            fact("calendar", Count.grouped(since / 7), since / 7 == 1 ? "full week" : "full weeks", "detail-weeks")
            fact("moon.fill", Count.grouped(Count.months(from: c.day, to: nav.today)), Count.months(from: c.day, to: nav.today) == 1 ? "month" : "months", "detail-months")
            fact("gift.fill", Count.toAnniversary(c.day, today: nav.today).map(Count.grouped) ?? "–", Count.toAnniversary(c.day, today: nav.today) == 1 ? "day to the anniversary" : "days to the anniversary", "detail-anniversary")
        }
        nextLine(c)
    }

    @ViewBuilder private func arrived(_ since: Int) -> some View {
        Image(systemName: "party.popper.fill").font(.system(size: 54, weight: .bold)).padding(.top, 10).accessibilityHidden(true)
        Text("It's here!").font(.system(size: 54, weight: .heavy, design: .rounded)).accessibilityIdentifier("detail-here")
        Text(since == 0 ? "Today is the day." : "\(Count.grouped(since)) \(since == 1 ? "day" : "days") ago.")
            .font(.title3.weight(.semibold)).padding(.bottom, 10).accessibilityIdentifier("detail-since")
    }

    @ViewBuilder private func nextLine(_ c: Countdown) -> some View {
        if let next = Count.nextMilestone(c, today: nav.today) {
            Label("Next milestone: \(Count.grouped(next.days)) \(next.days == 1 ? "day" : "days"), on \(niceDay(next.day))", systemImage: "flag.fill")
                .font(.footnote.weight(.semibold)).padding(.top, 2).accessibilityIdentifier("detail-next")
        }
    }

    /// Share, the bell, Change: three the same size, each with its word.
    private func buttons(_ c: Countdown) -> some View {
        HStack(spacing: 6) {
            ShareLink(item: SharePicture(countdown: c, today: nav.today), preview: SharePreview(c.title, image: Image(systemName: c.symbol))) {
                action("square.and.arrow.up", "Share")
            }
            .accessibilityIdentifier("detail-share")
            // "On" only when this device's notices are on too; a tap on "off" switches on whatever is missing.
            let on = c.notify && reminding.noticesOn
            Button {
                if on { store.setNotify(c.id, false) }
                else { Task { await reminding.setNotices(true); if reminding.noticesOn { store.setNotify(c.id, true) } } }
            } label: { action(on ? "bell.fill" : "bell.slash.fill", on ? "Notices on" : "Notices off") }
                .accessibilityIdentifier("detail-bell")
            Button { nav.sheet = .edit(c.id) } label: { action("square.and.pencil", "Change") }
                .accessibilityIdentifier("detail-change")
        }
        .buttonStyle(.plain)
        .padding(.top, 10)
    }
    private func action(_ symbol: String, _ word: String) -> some View {
        VStack(spacing: 2) {
            Image(systemName: symbol).font(.system(size: 22, weight: .semibold))
            Text(word).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 54)
        .background(.white.opacity(0.22), in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
    }

    private func pill(_ text: String) -> some View {
        Text(text).font(.subheadline.weight(.semibold)).multilineTextAlignment(.center)
            .padding(.horizontal, 12).padding(.vertical, 5)
            .background(.white.opacity(0.22), in: Capsule())
    }
    private func fact(_ symbol: String, _ number: String, _ word: String, _ id: String) -> some View {
        VStack(spacing: 0) {
            Image(systemName: symbol).font(.system(size: 22, weight: .semibold)).frame(height: 26).accessibilityHidden(true)
            Text(number).font(.system(size: 26, weight: .heavy, design: .rounded)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
            Text(word).font(.footnote.weight(.semibold)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 84)
        .padding(.horizontal, 2)
        .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(id)
    }

    // MARK: Words and milestones

    private func longDay(_ day: String) -> String {
        guard let d = Day.date(day) else { return day }
        return d.formatted(.dateTime.weekday(.wide).day().month(.wide).year())
    }
    private func untilMidnight(_ now: Date) -> String {
        let cal = Calendar.current
        let next = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: now)) ?? now
        let s = max(0, Int(next.timeIntervalSince(now)))
        return String(format: "and %d h %02d m %02d s", s / 3600, s % 3600 / 60, s % 60)
    }

    /// Passed a milestone since this device last showed this countdown: confetti, once.
    private func look(_ c: Countdown) {
        let number: Int, up: Bool
        switch Count.phase(c, today: nav.today) {
        case .waiting(let left): number = left; up = false
        case .counting(let since): number = since; up = true
        case .arrived: return
        }
        let d = store.isTestRun ? (UserDefaults(suiteName: "AMSCountDown-Test") ?? .standard) : UserDefaults.standard
        let key = "seen-\(c.id)-\(c.day)-\(up ? "up" : "down")"
        let prev = d.object(forKey: key) as? Int
        d.set(number, forKey: key)
        var passed = Count.crossed(from: prev, to: number, counting: up)
        if store.isTestRun, LaunchArg.has("-confetti") { passed = 100 }
        guard let passed else { return }
        withAnimation { milestone = up ? "Milestone: \(Count.grouped(passed)) \(passed == 1 ? "day" : "days")!" : "Milestone: \(Count.grouped(passed)) \(passed == 1 ? "day" : "days") to go!" }
        Task { try? await Task.sleep(nanoseconds: 5_000_000_000); withAnimation { milestone = nil } }
    }
}

/// The wait as dots: filled = behind you, ringed = now, pale = ahead.
struct Dots: View {
    var total: Int
    var passed: Int
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 10, maximum: 10), spacing: 5)], spacing: 5) {
            ForEach(0..<total, id: \.self) { i in
                if i == passed {
                    Circle().fill(.white).frame(width: 10, height: 10).overlay(Circle().stroke(.white.opacity(0.6), lineWidth: 2.5).frame(width: 15, height: 15))
                } else {
                    Circle().fill(.white.opacity(i < passed ? 1 : 0.3)).frame(width: 10, height: 10)
                }
            }
        }
        .padding(.horizontal, 8)
        .accessibilityElement()
        .accessibilityLabel("\(passed) of \(total) behind you")
        .accessibilityIdentifier("detail-dots")
    }
}

/// Confetti falling for a few seconds, with what was passed in words.
struct Confetti: View {
    var text: String
    @State private var fall = false
    private let symbols = ["party.popper.fill", "sparkles", "star.fill"]
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                ForEach(0..<18, id: \.self) { i in
                    Image(systemName: symbols[i % 3])
                        .font(.system(size: CGFloat(18 + (i % 3) * 8), weight: .bold))
                        .foregroundStyle(.white)
                        .rotationEffect(.degrees(fall ? Double(i * 47 % 360) : 0))
                        .position(x: geo.size.width * CGFloat((i * 61 + 7) % 100) / 100, y: fall ? geo.size.height + 40 : -40)
                        .animation(.easeIn(duration: 2.4 + Double(i % 4) * 0.4).delay(Double(i % 5) * 0.25), value: fall)
                }
                Text(text).font(.headline).foregroundStyle(.white)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(.black.opacity(0.45), in: Capsule())
                    .padding(.top, 8)
                    .accessibilityIdentifier("detail-milestone")
            }
        }
        .onAppear { fall = true }
    }
}

// MARK: - The picture to share

/// A countdown as a picture (1080 × 1350), made when it is shared.
struct SharePicture: Transferable {
    let countdown: Countdown
    let today: String
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { p in
            guard let data = await p.png() else { throw CocoaError(.fileWriteUnknown) }
            return data
        }
        .suggestedFileName { $0.countdown.title }
    }
    @MainActor func png() -> Data? {
        let r = ImageRenderer(content: ShareCard(countdown: countdown, today: today).frame(width: 540, height: 675))
        r.scale = 2
        #if canImport(UIKit)
        return r.uiImage?.pngData()
        #else
        guard let tiff = r.nsImage?.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { return nil }
        return rep.representation(using: .png, properties: [:])
        #endif
    }
}

struct ShareCard: View {
    let countdown: Countdown
    let today: String
    var body: some View {
        let phase = Count.phase(countdown, today: today)
        let big = Count.big(countdown, unit: .days, today: today)
        ZStack {
            Theme.gradient(countdown.paint)
            VStack(spacing: 8) {
                Image(systemName: countdown.symbol).font(.system(size: 64, weight: .semibold))
                    .frame(width: 130, height: 130).background(.white.opacity(0.22), in: Circle())
                Text(countdown.title).font(.system(size: 40, weight: .bold)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.6)
                if case .arrived = phase {
                    Text("It's here!").font(.system(size: 84, weight: .heavy, design: .rounded))
                } else {
                    Text(big.number).font(.system(size: 170, weight: .heavy, design: .rounded)).lineLimit(1).minimumScaleFactor(0.4)
                    Text(big.label).font(.system(size: 26, weight: .heavy)).tracking(2)
                }
                Text(niceDay(countdown.day)).font(.system(size: 24, weight: .medium)).opacity(0.9).padding(.top, 6)
            }
            .foregroundStyle(.white)
            .padding(30)
        }
    }
}
