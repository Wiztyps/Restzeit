import RestzeitCore
import SwiftUI

/// Farbthema, hell oder dunkel, Verhalten beim Öffnen.
struct AppearanceView: View {
    @Environment(\.theme) private var theme

    @AppStorage(SharedKey.colorTheme, store: AppGroup.defaults) private var colorTheme = ThemeID.standard.rawValue
    @AppStorage(SharedKey.countdownStyle, store: AppGroup.defaults) private var styleRaw = CountdownStyle.days.rawValue
    @AppStorage(SharedKey.hannahActive, store: AppGroup.defaults) private var hannahActive = false
    @AppStorage(SettingsKey.iconDesign, store: AppGroup.defaults) private var iconDesign = AppIconDesign.treppe.rawValue
    @AppStorage(SettingsKey.matchIcon, store: AppGroup.defaults) private var matchIcon = true
    @AppStorage(SettingsKey.appearance, store: AppGroup.defaults) private var appearance = AppearanceChoice.system.rawValue
    @AppStorage(SettingsKey.startMode, store: AppGroup.defaults) private var startMode = OverviewMode.time.rawValue
    @AppStorage(SettingsKey.quickEntryOnLaunch, store: AppGroup.defaults) private var quickEntryOnLaunch = false
    @AppStorage(SettingsKey.workspacesEnabled, store: AppGroup.defaults) private var workspacesEnabled = false

    var body: some View {
        Form {
            Group {
                if hannahActive {
                    Section {
                        Text(L("\(HannahInfo.name) bringt eigene Farben mit. Farbthemen und Arbeitsansicht gelten wieder, sobald du den Modus ausschaltest.",
                               "\(HannahInfo.name) comes with its own colors. Color themes and the work view apply again once you turn the mode off."))
                            .font(.footnote)
                            .foregroundStyle(theme.ink2)
                    }
                } else {
                    themeSection
                }
                iconSection
                Section {
                    SegmentBar(AppearanceChoice.allCases.map { ($0.rawValue, $0.title) }, selection: $appearance)
                        .listRowInsets(EdgeInsets(top: 8, leading: 10, bottom: 8, trailing: 10))
                } header: {
                    SectionTitle(title: L("Hell oder dunkel", "Light or dark"))
                }
                Section {
                    Toggle(isOn: $quickEntryOnLaunch) {
                        SettingsText(L("Schreibfeld sofort zeigen", "Show entry field right away"),
                                     detail: L("Beim Öffnen lostippen oder das Feld wegwischen", "Start typing when you open the app, or swipe it away"))
                    }
                    Picker(L("Startansicht", "Start view"), selection: $startMode) {
                        ForEach(OverviewMode.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                } header: {
                    SectionTitle(title: L("Beim Öffnen", "On opening"))
                }
                if !hannahActive {
                    Section {
                        Toggle(isOn: $workspacesEnabled) {
                            SettingsText(L("Privat und Arbeit trennen", "Separate personal and work"),
                                         detail: L("Umschalter oben in der Übersicht", "Switch at the top of the overview"))
                        }
                        if workspacesEnabled {
                            NavigationLink(value: SettingsRoute.lists) {
                                Text(L("Listen zuordnen", "Assign lists"))
                            }
                        }
                    } footer: {
                        Text(L("Die Arbeitsansicht zeigt deine Einträge als schlichte Tabelle mit Frist, Vorgang und Rest. Jede Liste gehört zu Privat, Arbeit oder beidem.",
                               "The work view shows your entries as a plain table with due date, task and time left. Every list belongs to personal, work or both."))
                    }
                }
                Section {
                    Picker(L("Zeitangabe", "Time format"), selection: $styleRaw) {
                        Text(L("In Tagen", "In days")).tag(CountdownStyle.days.rawValue)
                        Text(L("Jahre, Monate, Tage", "Years, months, days")).tag(CountdownStyle.detailed.rawValue)
                    }
                } footer: {
                    Text(styleRaw == CountdownStyle.days.rawValue
                         ? L("Beispiel: „In 412 Tagen“", "Example: “In 412 days”")
                         : L("Beispiel: „In 1 Jahr, 1 Monat und 16 Tagen“ (ab 30 Tagen)", "Example: “In 1 year, 1 month and 16 days” (from 30 days)"))
                }
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(L("Darstellung", "Appearance"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: iconDesign) { AppIconService.apply() }
        .onChange(of: matchIcon) { AppIconService.apply() }
        // Beim Durchprobieren der Farbthemen soll iOS nicht jedes Mal einen neuen Hinweis zeigen.
        .onDisappear { AppIconService.apply() }
        .onChange(of: styleRaw) { DataCoordinator.shared.dataChanged() }
    }

    private var themeSection: some View {
        Section {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 14) {
                ForEach(ThemeID.selectable) { id in
                    Button {
                        withAnimation { colorTheme = id.rawValue }
                    } label: {
                        ThemeSwatch(theme: .theme(id), isSelected: colorTheme == id.rawValue)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(id.name)
                    .accessibilityAddTraits(colorTheme == id.rawValue ? .isSelected : [])
                }
            }
            .padding(.vertical, 6)
            .sensoryFeedback(.selection, trigger: colorTheme)
        } header: {
            SectionTitle(title: L("Farbthema", "Color theme"), detail: AppTheme.theme(raw: colorTheme).id.name)
        }
    }

    private var iconSection: some View {
        let iconTheme = matchIcon ? theme : AppTheme.theme(.standard)
        return Section {
            HStack(spacing: 8) {
                ForEach(AppIconDesign.allCases) { design in
                    let isSelected = iconDesign == design.rawValue
                    Button {
                        iconDesign = design.rawValue
                    } label: {
                        VStack(spacing: 6) {
                            AppIconPreview(design: design, size: 64)
                                .environment(\.theme, iconTheme)
                                .padding(4)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 19, style: .continuous)
                                        .strokeBorder(isSelected ? theme.accent : Color.clear, lineWidth: 2.5)
                                }
                            Text(design.title)
                                .font(.caption.weight(isSelected ? .semibold : .regular))
                                .foregroundStyle(isSelected ? theme.ink : theme.ink2)
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(design.title)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(.vertical, 6)
            .sensoryFeedback(.selection, trigger: iconDesign)
            if AppIconDesign(rawValue: iconDesign)?.followsTheme ?? true {
                Toggle(L("In den Farben des Themas", "Use the theme colors"), isOn: $matchIcon)
            }
        } header: {
            SectionTitle(title: L("App-Symbol", "App icon"))
        }
    }
}

/// Probe eines Farbthemas, wie im App-Symbol: Leitfarbe mit einem Punkt in der Signalfarbe.
private struct ThemeSwatch: View {
    @Environment(\.theme) private var current
    let theme: AppTheme
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(theme.main)
                .frame(width: 48, height: 48)
                .overlay(alignment: .bottomTrailing) {
                    Circle().fill(theme.signal).frame(width: 12, height: 12).padding(8)
                }
            .padding(3.5)
            .overlay {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(isSelected ? current.accent : Color.clear, lineWidth: 2.5)
            }
            Text(theme.id.name)
                .font(.caption.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? current.ink : current.ink2)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }
}

struct SettingsText: View {
    @Environment(\.theme) private var theme
    let title: String
    let detail: String

    init(_ title: String, detail: String) {
        self.title = title
        self.detail = detail
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
            Text(detail)
                .font(.footnote)
                .foregroundStyle(theme.ink2)
        }
    }
}
