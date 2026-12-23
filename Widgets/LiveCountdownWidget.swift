import ActivityKit
import RestzeitCore
import SwiftUI
import WidgetKit

/// Countdown bis zum nächsten Termin: auf dem Sperrbildschirm und, wo vorhanden, in der Dynamic Island.
/// Uhr und Balken laufen in iOS selbst weiter, die App muss dafür nicht offen sein.
struct LiveCountdownWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: CountdownAttributes.self) { context in
            LockScreenCountdown(context: context)
        } dynamicIsland: { context in
            LanguageChoice.apply()
            let signal = AppTheme.selected.signal
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: context.state.symbolName)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(signal)
                        .padding(.leading, 6)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    CountdownClock(context: context, size: 26)
                        .padding(.trailing, 6)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        CountdownText(context: context)
                        CountdownBar(context: context, tint: signal)
                    }
                    .padding(.horizontal, 6)
                }
            } compactLeading: {
                Image(systemName: context.state.symbolName)
                    .foregroundStyle(signal)
            } compactTrailing: {
                CountdownClock(context: context, size: 15)
                    .frame(width: 58)
            } minimal: {
                Image(systemName: context.state.symbolName)
                    .foregroundStyle(signal)
            }
            .keylineTint(signal)
            .widgetURL(AppFormat.url(for: context.attributes.itemID))
        }
    }
}

private struct LockScreenCountdown: View {
    let context: ActivityViewContext<CountdownAttributes>

    var body: some View {
        let _ = LanguageChoice.apply()
        let theme = AppTheme.selected
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: context.state.symbolName)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(theme.signal)
                    .frame(width: 26)
                    .accessibilityHidden(true)
                CountdownText(context: context, titleLines: 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                CountdownClock(context: context, size: 30)
                    .frame(width: 122)
            }
            CountdownBar(context: context, tint: theme.signal)
        }
        .foregroundStyle(theme.onMain)
        .fontDesign(theme.fontDesign)
        .padding(16)
        .activityBackgroundTint(theme.main)
        .activitySystemActionForegroundColor(theme.onMain)
        .widgetURL(AppFormat.url(for: context.attributes.itemID))
    }
}

/// Titel, darunter Uhrzeit und Ort.
private struct CountdownText: View {
    let context: ActivityViewContext<CountdownAttributes>
    var titleLines = 1

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(context.state.title)
                .font(.headline)
                .lineLimit(titleLines)
            Text([AppFormat.dates.time(context.attributes.due), context.state.place].filter { !$0.isEmpty }.joined(separator: " · "))
                .font(.footnote)
                .monospacedDigit()
                .opacity(0.8)
                .lineLimit(1)
        }
    }
}

/// Verbleibende Zeit. Ist sie um und die App lief seither nicht, steht hier „Jetzt“.
private struct CountdownClock: View {
    let context: ActivityViewContext<CountdownAttributes>
    let size: CGFloat

    var body: some View {
        Group {
            if context.isStale {
                Text(context.state.isTask ? L("Fällig", "Due") : L("Jetzt", "Now"))
            } else {
                Text(timerInterval: range(of: context), countsDown: true)
                    .monospacedDigit()
            }
        }
        .font(.system(size: size, weight: .semibold))
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .multilineTextAlignment(.trailing)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

/// Balken, der bis zum Termin leer läuft.
private struct CountdownBar: View {
    let context: ActivityViewContext<CountdownAttributes>
    let tint: Color

    var body: some View {
        ProgressView(timerInterval: range(of: context), countsDown: true) {
            EmptyView()
        } currentValueLabel: {
            EmptyView()
        }
        .progressViewStyle(.linear)
        .tint(tint)
        .accessibilityHidden(true)
    }
}

private func range(of context: ActivityViewContext<CountdownAttributes>) -> ClosedRange<Date> {
    min(context.attributes.start, context.attributes.due)...context.attributes.due
}
