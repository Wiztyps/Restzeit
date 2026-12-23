import RestzeitCore
import SwiftUI

/// Farbthema, hell oder dunkel, Schreibfeld und Übersicht.
struct AppearanceView: View {
    @Environment(\.theme) private var theme

    @AppStorage(SharedKey.colorTheme, store: AppGroup.defaults) private var colorTheme = ThemeID.standard.rawValue
    @AppStorage(SharedKey.countdownStyle, store: AppGroup.defaults) private var styleRaw = CountdownStyle.days.rawValue
    @AppStorage(SharedKey.hannahActive, store: AppGroup.defaults) private var hannahActive = false
    @AppStorage(SharedKey.hannahColor, store: AppGroup.defaults) private var hannahColor = ThemeID.hannahconda.rawValue
    @AppStorage(SettingsKey.iconDesign, store: AppGroup.defaults) private var iconDesign = AppIconDesign.treppe.rawValue
    @AppStorage(SettingsKey.matchIcon, store: AppGroup.defaults) private var matchIcon = true
    @AppStorage(SettingsKey.appearance, store: AppGroup.defaults) private var appearance = AppearanceChoice.system.rawValue
    @AppStorage(SettingsKey.startMode, store: AppGroup.defaults) private var startMode = OverviewMode.all
    @AppStorage(SettingsKey.quickEntryOnLaunch, store: AppGroup.defaults) private var quickEntryOnLaunch = false
    @AppStorage(SettingsKey.quickEntryStaysOpen, store: AppGroup.defaults) private var quickEntryStaysOpen = false

    var body: some View {
        Form {
            Group {
                if hannahActive {
                    themeSection(ThemeID.playful, selection: $hannahColor,
                                 footer: L("Die übrigen Farbthemen und die Trennung von Privat und Arbeit gelten wieder, sobald du den Spielmodus ausschaltest.",
                                           "The other color themes and the separation of personal and work apply again once you turn the playful mode off."))
                } else {
                    themeSection(ThemeID.selectable, selection: $colorTheme)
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
                        SettingsText(L("Beim Öffnen sofort zeigen", "Show when the app opens"),
                                     detail: L("Lostippen oder das Feld wegwischen", "Start typing, or swipe it away"))
                    }
                    Toggle(isOn: $quickEntryStaysOpen) {
                        SettingsText(L("Nach dem Hinzufügen offen lassen", "Keep open after adding"),
                                     detail: L("Für mehrere Einträge hintereinander, getippt oder gesprochen", "For several entries in a row, typed or spoken"))
                    }
                } header: {
                    SectionTitle(title: L("Schreibfeld", "Entry field"))
                }
                Section {
                    Picker(L("Startansicht", "Start view"), selection: $startMode) {
                        ForEach(OverviewMode.allCases) { Text($0.title).tag($0) }
                    }
                    Picker(L("Zeitangabe", "Time format"), selection: $styleRaw) {
                        Text(L("In Tagen", "In days")).tag(CountdownStyle.days.rawValue)
                        Text(L("Jahre, Monate, Tage", "Years, months, days")).tag(CountdownStyle.detailed.rawValue)
                    }
                } header: {
                    SectionTitle(title: L("Übersicht", "Overview"))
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

    private func themeSection(_ choices: [ThemeID], selection: Binding<String>, footer: String? = nil) -> some View {
        let selected = choices.first { $0.rawValue == selection.wrappedValue } ?? choices[0]
        return Section {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 14) {
                ForEach(choices) { id in
                    Button {
                        withAnimation { selection.wrappedValue = id.rawValue }
                    } label: {
                        ThemeSwatch(theme: .theme(id), isSelected: id == selected)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(id.name)
                    .accessibilityAddTraits(id == selected ? .isSelected : [])
                }
            }
            .padding(.vertical, 6)
            .sensoryFeedback(.selection, trigger: selected)
        } header: {
            SectionTitle(title: L("Farbthema", "Color theme"), detail: selected.name)
        } footer: {
            if let footer { Text(footer) }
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
