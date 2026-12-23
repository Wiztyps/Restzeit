import RestzeitCore
import SwiftUI

/// Seiten der Einführung, in dieser Reihenfolge.
enum IntroPage: Int, CaseIterable, Identifiable {
    case welcome, sentence, overview, everywhere

    var id: Int { rawValue }
    static let last: IntroPage = .everywhere

    var title: String {
        switch self {
        case .welcome: return L("Willkommen bei \(AppInfo.name)", "Welcome to \(AppInfo.name)")
        case .sentence: return L("Ein Satz genügt", "One sentence is enough")
        case .overview: return L("Nichts geht unter", "Nothing slips away")
        case .everywhere: return L("Überall dabei", "Wherever you look")
        }
    }

    var text: String {
        switch self {
        case .welcome:
            return L("\(AppInfo.name) zeigt dir, wie viel Zeit bis zu deinen Aufgaben, Fristen und Terminen bleibt.",
                     "\(AppInfo.name) shows you how much time is left until your tasks, deadlines and events.")
        case .sentence:
            return L("Tippe oder sprich, was ansteht. Datum, Uhrzeit und Ort erkennt die App. Aus Safari, Mail oder Fotos teilst du es direkt an \(AppInfo.name).",
                     "Type or say what is coming up. The app recognizes date, time and place. From Safari, Mail or Photos, share it straight to \(AppInfo.name).")
        case .overview:
            return L("Überfälliges bleibt stehen, bis es erledigt ist. Was keinen Termin hat, steht gleich nach „Heute“. Wiederkehrendes zählt auf Wunsch ab dem Tag der Erledigung neu.",
                     "Overdue tasks stay until they are done. Anything without a date comes right after “Today”. Repeating tasks can count again from the day you finish them.")
        case .everywhere:
            return L("Verbunden mit Kalender und Erinnerungen gilt jede Änderung auf beiden Seiten. Widgets zeigen dir die Zeit, ohne dass du die App öffnest.",
                     "Connected to Calendar and Reminders, every change counts on both sides. Widgets show you the time without opening the app.")
        }
    }
}

/// Zeigt auf vier Seiten, was die App kann. Jede Seite spielt ihre Szene ab, sobald sie zu sehen ist.
///
/// Kommt vor dem ersten Start und lässt sich in den Einstellungen unter „Hilfe und Info“ noch einmal ansehen.
struct IntroPager: View {
    @Binding var page: IntroPage
    /// Beschriftung des Knopfs auf der letzten Seite.
    let finishTitle: String
    let onFinish: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button(L("Überspringen", "Skip"), action: onFinish)
                    .foregroundStyle(theme.accent)
                    .frame(minHeight: 44)
                    // Auf der letzten Seite führt der große Knopf ohnehin weiter.
                    .opacity(page == .last ? 0 : 1)
                    .disabled(page == .last)
                    .accessibilityHidden(page == .last)
            }
            .padding(.horizontal, 20)
            TabView(selection: $page) {
                ForEach(IntroPage.allCases) { item in
                    IntroPageView(page: item, isActive: item == page)
                        .tag(item)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            VStack(alignment: .leading, spacing: 18) {
                PageMarks(count: IntroPage.allCases.count, current: page.rawValue)
                    .padding(.leading, 6)
                Button(page == .last ? finishTitle : L("Weiter", "Continue"), action: advance)
                    .buttonStyle(MainButtonStyle())
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 16)
            .frame(maxWidth: 520)
        }
        .background(theme.page.ignoresSafeArea())
    }

    private func advance() {
        guard let next = IntroPage(rawValue: page.rawValue + 1) else {
            onFinish()
            return
        }
        withAnimation { page = next }
    }
}

/// Seitenanzeige wie die Zeitskala: ein Strich je Seite, der aktuelle ist höher.
private struct PageMarks: View {
    @Environment(\.theme) private var theme
    let count: Int
    let current: Int

    var body: some View {
        HStack(alignment: .bottom, spacing: 7) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index == current ? theme.accent : theme.ink2.opacity(0.45))
                    .frame(width: 3, height: index == current ? 16 : 10)
            }
        }
        .frame(height: 16, alignment: .bottom)
        .animation(.snappy, value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L("Seite \(current + 1) von \(count)", "Page \(current + 1) of \(count)"))
    }
}

private struct IntroPageView: View {
    @Environment(\.theme) private var theme
    let page: IntroPage
    let isActive: Bool

    var body: some View {
        GeometryReader { proxy in
            let width = max(0, min(proxy.size.width - 32, 440))
            // Quadratisch, solange darunter genug Platz für den Text bleibt.
            let stage = CGSize(width: width, height: min(width, max(230, proxy.size.height * 0.62)))
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    scene(size: stage)
                        .background(LinearGradient(colors: [theme.main2, theme.main], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.62)))
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                        .accessibilityHidden(true)
                    Text(page.title)
                        .font(.title.weight(.bold))
                        .foregroundStyle(theme.ink)
                        .padding(.top, 26)
                        .padding(.horizontal, 6)
                        .accessibilityAddTraits(.isHeader)
                    Text(page.text)
                        .foregroundStyle(theme.ink2)
                        .lineSpacing(2)
                        .padding(.top, 7)
                        .padding(.horizontal, 6)
                }
                .frame(width: width)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    @ViewBuilder
    private func scene(size: CGSize) -> some View {
        switch page {
        case .welcome: DaysScene(isActive: isActive, size: size)
        case .sentence: FittedScene(size: size) { SentenceScene(isActive: isActive) }
        case .overview: FittedScene(size: size) { OverviewScene(isActive: isActive) }
        case .everywhere: FittedScene(size: size) { EverywhereScene(isActive: isActive) }
        }
    }
}

/// Die Szenen sind Bilder: in fester Größe gezeichnet und als Ganzes angepasst.
private struct FittedScene<Content: View>: View {
    static var side: CGFloat { 358 }
    let size: CGSize
    @ViewBuilder let content: Content

    var body: some View {
        content
            .dynamicTypeSize(.large)
            .frame(width: Self.side, height: Self.side)
            .scaleEffect(min(size.width, size.height) / Self.side)
            .frame(width: size.width, height: size.height)
    }
}

// MARK: - Szenen

/// Jede Stufe ist ein Tag: Mit jedem Hüpfer der Kugel rückt der Termin näher.
private struct DaysScene: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let isActive: Bool
    let size: CGSize
    @State private var step = 0

    var body: some View {
        ZStack(alignment: .topTrailing) {
            StairScene(position: Double(step))
            VStack(alignment: .trailing, spacing: 0) {
                Text(L("Urlaub am Meer", "Beach vacation"))
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(theme.onMain.opacity(0.82))
                Text(value)
                    .font(.system(size: 44, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(theme.onMain)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.snappy, value: step)
            }
            .padding(.top, 20)
            .padding(.trailing, 22)
        }
        .frame(width: size.width, height: size.height)
        .task(id: isActive) { await play() }
    }

    private var value: String {
        switch step {
        case 0: return AppText.days(3)
        case 1: return AppText.days(2)
        case 2: return L("Morgen", "Tomorrow")
        default: return L("Heute", "Today")
        }
    }

    private func play() async {
        guard await isOnScreen(isActive, reset: { step = 0 }) else { return }
        guard !reduceMotion else {
            step = 1
            return
        }
        for next in 1...3 {
            guard await pause(next == 1 ? 900 : 1200) else { return }
            withAnimation(.linear(duration: 0.55)) { step = next }
        }
    }
}

/// Ein Satz tippt sich selbst, darunter erscheint der erkannte Eintrag.
private struct SentenceScene: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let isActive: Bool
    @State private var typed = 0
    @State private var isRecognized = false

    private let sentence = AppText.introSentence
    /// Wirklich ausgelesen, nicht nur gezeichnet.
    private let entry = SmartParser.quick(AppText.introSentence, now: .now, calendar: AppFormat.calendar)

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                // Der unsichtbare ganze Satz hält das Feld von Anfang an gleich groß.
                Text(sentence)
                    .hidden()
                    .overlay(alignment: .topLeading) {
                        Text(sentence.prefix(typed)) + Text(verbatim: "|").foregroundStyle(isRecognized ? Color.clear : theme.accent)
                    }
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "mic")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(theme.accent)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 84)
            .introCard(theme)
            Capsule()
                .fill(theme.onMain.opacity(0.45))
                .frame(width: 2, height: 14)
                .padding(.vertical, 6)
                .opacity(isRecognized ? 1 : 0)
            HStack(alignment: .top, spacing: 12) {
                IntroRing(color: "#C2305E")
                VStack(alignment: .leading, spacing: 9) {
                    Text(entry.title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(theme.ink)
                    FlowLayout(spacing: 7) {
                        if let date = entry.date {
                            DetailChip(text: AppFormat.listDate(date, isAllDay: entry.isAllDay), systemImage: "calendar", tint: theme.accent)
                        }
                        if !entry.location.isEmpty {
                            DetailChip(text: entry.location, systemImage: "mappin.and.ellipse", tint: theme.accent)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 15)
            .introCard(theme)
            .opacity(isRecognized ? 1 : 0)
            .offset(y: isRecognized ? 0 : -14)
            Spacer(minLength: 0)
            HStack {
                way("keyboard", L("Tippen", "Type"))
                Spacer()
                way("mic", L("Sprechen", "Speak"))
                Spacer()
                way("square.and.arrow.up", L("Teilen", "Share"))
            }
            .padding(.horizontal, 16)
        }
        .padding(.horizontal, 18)
        .padding(.top, 32)
        .padding(.bottom, 22)
        .task(id: isActive) { await play() }
    }

    private func way(_ symbol: String, _ title: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: symbol)
            Text(title)
        }
        .font(.system(size: 14, weight: .medium))
        .foregroundStyle(theme.onMain.opacity(0.92))
    }

    private func play() async {
        guard await isOnScreen(isActive, reset: {
            typed = 0
            isRecognized = false
        }) else { return }
        guard !reduceMotion else {
            typed = sentence.count
            isRecognized = true
            return
        }
        guard await pause(500) else { return }
        while typed < sentence.count {
            typed += 1
            guard await pause(38) else { return }
        }
        guard await pause(350) else { return }
        withAnimation(.spring(duration: 0.45, bounce: 0.25)) { isRecognized = true }
    }
}

/// Überfällig, heute, ohne Termin. Eine Aufgabe wird abgehakt.
private struct OverviewScene: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let isActive: Bool
    @State private var isDone = false

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            section(L("Überfällig", "Overdue")) {
                row(L("Wasserfilter wechseln", "Change water filter"), color: "#1F8A5B") {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(verbatim: "−3").font(.system(size: 19, weight: .bold)).foregroundStyle(theme.over)
                        Text(L("Tage", "days")).font(.system(size: 12)).foregroundStyle(theme.ink2)
                    }
                }
            }
            section(L("Heute", "Today")) {
                row(L("Pflanzen gießen", "Water the plants"), color: "#1F8A5B", isDone: isDone) {
                    Text(L("Heute", "Today")).font(.system(size: 16, weight: .semibold)).foregroundStyle(theme.accent)
                }
            }
            section(AppText.noDate) {
                row(L("Fahrrad zur Werkstatt", "Take the bike in for repair"), color: "#C2305E") { EmptyView() }
            }
        }
        .padding(.horizontal, 18)
        .task(id: isActive) { await play() }
    }

    private func section<Row: View>(_ title: String, @ViewBuilder row: () -> Row) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 13.5, weight: .medium))
                .foregroundStyle(theme.onMain.opacity(0.84))
                .padding(.horizontal, 4)
            row()
        }
    }

    private func row<Value: View>(_ title: String, color: String, isDone: Bool = false, @ViewBuilder value: () -> Value) -> some View {
        HStack(spacing: 12) {
            IntroRing(color: color, isOn: isDone)
            Text(title)
                .font(.system(size: 16.5, weight: .semibold))
                .foregroundStyle(isDone ? theme.ink2 : theme.ink)
                .strikethrough(isDone, color: theme.ink2)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            value()
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
        .introCard(theme)
    }

    private func play() async {
        guard await isOnScreen(isActive, reset: { isDone = false }) else { return }
        guard !reduceMotion else {
            isDone = true
            return
        }
        guard await pause(1300) else { return }
        withAnimation(.snappy) { isDone = true }
    }
}

/// Die App zwischen Erinnerungen und Kalender: Ein Haken erscheint überall. Darunter ein Widget.
private struct EverywhereScene: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let isActive: Bool
    /// 0 = nichts abgehakt, 1 = in der App, 2 = überall.
    @State private var stage = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                tile(L("Erinnerungen", "Reminders"), isDone: stage > 1) { symbol("checklist") }
                arrows
                tile(AppInfo.name, isDone: stage > 0) {
                    LogoView(size: 68)
                        .overlay {
                            RoundedRectangle(cornerRadius: 68 * 0.2237, style: .continuous).strokeBorder(theme.onMain.opacity(0.4), lineWidth: 1.5)
                        }
                }
                arrows
                tile(L("Kalender", "Calendar"), isDone: stage > 1) { symbol("calendar") }
            }
            Spacer(minLength: 0)
            widget
        }
        .padding(.horizontal, 22)
        .padding(.top, 44)
        .padding(.bottom, 38)
        .task(id: isActive) { await play() }
    }

    private var widget: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(L("Als Widget", "As a widget"))
                .font(.system(size: 13.5, weight: .medium))
                .foregroundStyle(theme.onMain.opacity(0.84))
                .padding(.horizontal, 4)
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(L("Urlaub am Meer", "Beach vacation"))
                        .font(.system(size: 15.5, weight: .semibold))
                        .foregroundStyle(theme.ink)
                    Spacer()
                    Text(verbatim: "12")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(theme.ink)
                    Text(L("Tage", "days"))
                        .font(.system(size: 14))
                        .foregroundStyle(theme.ink2)
                }
                TimeScaleView(scale: TimeScale(unit: .day, count: 39, remaining: 12), color: theme.accent, current: theme.signal)
                    .frame(height: 16)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .introCard(theme)
        }
    }

    private func tile<Icon: View>(_ title: String, isDone: Bool, @ViewBuilder icon: () -> Icon) -> some View {
        VStack(spacing: 9) {
            icon()
                .frame(width: 68, height: 68)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 20, height: 20)
                        .background(Color(light: 0x2C7F44, dark: 0x3E8F55), in: Circle())
                        .padding(2.5)
                        .background(theme.main, in: Circle())
                        .scaleEffect(isDone ? 1 : 0.2)
                        .opacity(isDone ? 1 : 0)
                        .offset(x: 7, y: 7)
                }
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(theme.onMain.opacity(0.88))
                .lineLimit(1)
                .fixedSize()
        }
        .frame(width: 84)
    }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 28, weight: .medium))
            .foregroundStyle(theme.accent)
            .frame(width: 68, height: 68)
            .background(theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var arrows: some View {
        Image(systemName: "arrow.left.arrow.right")
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(theme.onMain)
            .frame(maxWidth: .infinity)
            .frame(height: 68)
    }

    private func play() async {
        guard await isOnScreen(isActive, reset: { stage = 0 }) else { return }
        guard !reduceMotion else {
            stage = 2
            return
        }
        for next in 1...2 {
            guard await pause(next == 1 ? 900 : 700) else { return }
            withAnimation(.spring(duration: 0.4, bounce: 0.4)) { stage = next }
        }
    }
}

// MARK: - Bausteine

/// Stellt die Szene zurück, damit sie bei jedem Blättern von vorn beginnt. Eine verlassene Seite wartet damit,
/// bis sie aus dem Bild ist.
@MainActor
private func isOnScreen(_ isActive: Bool, reset: () -> Void) async -> Bool {
    if !isActive {
        guard await pause(500) else { return false }
    }
    reset()
    return isActive
}

/// Wartet und meldet, ob die Seite noch zu sehen ist.
private func pause(_ milliseconds: Int) async -> Bool {
    try? await Task.sleep(for: .milliseconds(milliseconds))
    return !Task.isCancelled
}

/// Kreis zum Abhaken, wie in den Listen.
private struct IntroRing: View {
    @Environment(\.theme) private var theme
    let color: String
    var isOn = false

    var body: some View {
        ZStack {
            Circle().strokeBorder(Color.list(color), lineWidth: 1.75)
            Circle().fill(Color.list(color)).opacity(isOn ? 1 : 0)
            Image(systemName: "checkmark")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(theme.card)
                .opacity(isOn ? 1 : 0)
        }
        .frame(width: 24, height: 24)
    }
}

private extension View {
    func introCard(_ theme: AppTheme) -> some View {
        background(theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
