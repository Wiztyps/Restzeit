import Foundation
import RestzeitCore
import SwiftUI
import UIKit

/// Schreibt Einträge als A4-Liste zum Ausdrucken oder Verschicken.
@MainActor
enum PDFExporter {
    struct Section {
        var title: String
        var items: [CountdownItem]
    }

    struct Options {
        var includesNotes = true
        /// Kästchen zum Abhaken auf Papier.
        var includesCheckboxes = true
    }

    private enum Page {
        static let size = CGSize(width: 595, height: 842)
        static let margin: CGFloat = 48
        static let bottom: CGFloat = 60
        static var width: CGFloat { size.width - 2 * margin }
    }

    /// Erstellt die Datei und liefert ihren Ort (temporärer Ordner, zum Teilen).
    static func export(title: String, sections: [Section], options: Options, now: Date = .now) throws -> URL {
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: title,
            kCGPDFContextCreator as String: AppInfo.name
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: Page.size), format: format)
        let pages = layout(title: title, sections: sections, options: options, now: now)
        let data = renderer.pdfData { context in
            for (index, page) in pages.enumerated() {
                context.beginPage()
                page.forEach { $0.draw() }
                footer(page: index + 1, of: pages.count, now: now)
            }
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName(title: title, now: now))
        try data.write(to: url, options: .atomic)
        return url
    }

    // MARK: Aufbau

    /// Ein gezeichnetes Element an seinem Platz.
    private struct Block {
        var draw: () -> Void
    }

    private static var accent: UIColor { UIColor(AppTheme.selected.main).resolvedColor(with: UITraitCollection(userInterfaceStyle: .light)) }
    private static let ink = UIColor(rgb: 0x1A1B26)
    private static let gray = UIColor(rgb: 0x5D5E6A)
    private static let line = UIColor(rgb: 0xDADBE4)
    private static let red = UIColor(rgb: 0xC01E24)

    private static func layout(title: String, sections: [Section], options: Options, now: Date) -> [[Block]] {
        let calendar = AppFormat.calendar
        var pages: [[Block]] = []
        var page: [Block] = []
        var y = Page.margin

        func finishPage() {
            pages.append(page)
            page = []
            y = Page.margin
        }
        func reserve(_ height: CGFloat) {
            if y + height > Page.size.height - Page.bottom { finishPage() }
        }

        // Kopf
        let titleText = text(title, font: .systemFont(ofSize: 24, weight: .bold), color: ink)
        let total = sections.reduce(0) { $0 + $1.items.count }
        let subtitle = text(
            "\(AppFormat.fullDay(now)) · \(AppText.entries(total))",
            font: .systemFont(ofSize: 11, weight: .regular), color: gray
        )
        page.append(Block {
            titleText.draw(in: CGRect(x: Page.margin, y: Page.margin, width: Page.width, height: 32))
            subtitle.draw(in: CGRect(x: Page.margin, y: Page.margin + 33, width: Page.width, height: 16))
            accent.setFill()
            UIBezierPath(rect: CGRect(x: Page.margin, y: Page.margin + 56, width: Page.width, height: 1.5)).fill()
        })
        y = Page.margin + 72

        for section in sections where !section.items.isEmpty {
            // Überschrift nie allein ans Seitenende.
            reserve(24 + 40)
            let heading = text(section.title, font: .systemFont(ofSize: 12, weight: .semibold), color: accent)
            let headingY = y
            page.append(Block { heading.draw(in: CGRect(x: Page.margin, y: headingY, width: Page.width, height: 16)) })
            y += 22

            for item in section.items {
                let row = Row(item: item, options: options, now: now, calendar: calendar)
                reserve(row.height)
                let rowY = y
                page.append(Block { row.draw(at: rowY) })
                y += row.height
            }
            y += 14
        }
        if total == 0 {
            let empty = text(L("Keine Einträge", "No entries"), font: .systemFont(ofSize: 12), color: gray)
            page.append(Block { empty.draw(in: CGRect(x: Page.margin, y: Page.margin + 76, width: Page.width, height: 18)) })
        }
        finishPage()
        return pages
    }

    /// Eine Zeile: Kästchen, Titel mit Angaben, Termin, verbleibende Zeit.
    @MainActor
    private struct Row {
        let title: NSAttributedString
        let detail: NSAttributedString
        let notes: NSAttributedString?
        let date: NSAttributedString
        let rest: NSAttributedString
        let showsBox: Bool
        let isDone: Bool
        let textX: CGFloat
        let textWidth: CGFloat
        let titleHeight: CGFloat
        let detailHeight: CGFloat
        let notesHeight: CGFloat
        var height: CGFloat { 7 + titleHeight + detailHeight + notesHeight + 8 }

        private static let dateWidth: CGFloat = 96
        private static let restWidth: CGFloat = 62

        init(item: CountdownItem, options: Options, now: Date, calendar: Calendar) {
            let schedule = item.schedule
            let state = schedule.state(now: now, calendar: calendar)
            showsBox = options.includesCheckboxes && item.kind == .task
            isDone = schedule.isCompleted
            textX = Page.margin + (options.includesCheckboxes ? 22 : 0)
            let width = Page.margin + Page.width - Self.dateWidth - Self.restWidth - 12 - textX
            textWidth = width

            title = text(item.title, font: .systemFont(ofSize: 11.5, weight: .semibold), color: isDone ? gray : ink)
            var parts: [String] = []
            if let name = item.category?.name, !name.isEmpty { parts.append(name) }
            if schedule.rule.isRepeating { parts.append(AppText.ruleDescription(schedule.rule)) }
            if !item.location.isEmpty { parts.append(item.location) }
            if item.priority != .none { parts.append(L("Priorität", "Priority") + " " + AppText.priorityName(item.priority).lowercased()) }
            detail = text(parts.joined(separator: " · "), font: .systemFont(ofSize: 9.5), color: gray)

            var extra: [String] = []
            for entry in Checklist.decode(item.checklistRaw) { extra.append((entry.isDone ? "☑ " : "☐ ") + entry.text) }
            if options.includesNotes && !item.notes.isEmpty { extra.append(item.notes) }
            notes = extra.isEmpty ? nil : text(extra.joined(separator: "\n"), font: .systemFont(ofSize: 9.5), color: ink)

            let due = schedule.hasDueDate
                ? AppFormat.listDate(schedule.effectiveDueDate(now: now, calendar: calendar), isAllDay: schedule.isAllDay, now: now)
                : AppText.noDate
            date = text(due, font: .monospacedDigitSystemFont(ofSize: 9.5, weight: .regular), color: gray, alignment: .right)
            let badge = Countdown.badge(for: schedule, now: now, calendar: calendar, workdays: item.workdays(in: AppSettings.workdays))
            rest = text(
                [badge.value, badge.unit].filter { !$0.isEmpty }.joined(separator: " "),
                font: .monospacedDigitSystemFont(ofSize: 10, weight: .semibold),
                color: state == .overdue ? red : ink, alignment: .right
            )
            titleHeight = measure(title, width: width)
            detailHeight = parts.isEmpty ? 0 : measure(detail, width: width)
            notesHeight = notes.map { measure($0, width: width) + 3 } ?? 0
        }

        func draw(at y: CGFloat) {
            let top = y + 7
            if showsBox {
                gray.setStroke()
                let box = UIBezierPath(roundedRect: CGRect(x: Page.margin + 0.5, y: top + 1.5, width: 11, height: 11), cornerRadius: 2.5)
                box.lineWidth = 1
                box.stroke()
                if isDone {
                    let mark = UIBezierPath()
                    mark.move(to: CGPoint(x: Page.margin + 3, y: top + 7))
                    mark.addLine(to: CGPoint(x: Page.margin + 5.4, y: top + 9.6))
                    mark.addLine(to: CGPoint(x: Page.margin + 9.6, y: top + 4.4))
                    mark.lineWidth = 1.3
                    mark.stroke()
                }
            }
            title.draw(in: CGRect(x: textX, y: top, width: textWidth, height: titleHeight))
            detail.draw(in: CGRect(x: textX, y: top + titleHeight, width: textWidth, height: detailHeight))
            notes?.draw(in: CGRect(x: textX, y: top + titleHeight + detailHeight + 3, width: textWidth, height: notesHeight))
            let right = Page.margin + Page.width
            date.draw(in: CGRect(x: right - Self.restWidth - 8 - Self.dateWidth, y: top + 1, width: Self.dateWidth, height: 26))
            rest.draw(in: CGRect(x: right - Self.restWidth, y: top + 0.5, width: Self.restWidth, height: 26))
            line.setFill()
            UIBezierPath(rect: CGRect(x: textX, y: y + height - 0.5, width: right - textX, height: 0.5)).fill()
        }
    }

    private static func footer(page: Int, of count: Int, now: Date) {
        let left = text(AppInfo.name, font: .systemFont(ofSize: 9, weight: .medium), color: gray)
        let right = text(
            L("Seite \(page) von \(count)", "Page \(page) of \(count)"),
            font: .monospacedDigitSystemFont(ofSize: 9, weight: .regular), color: gray, alignment: .right
        )
        let y = Page.size.height - 40
        left.draw(in: CGRect(x: Page.margin, y: y, width: 200, height: 14))
        right.draw(in: CGRect(x: Page.size.width - Page.margin - 200, y: y, width: 200, height: 14))
    }

    // MARK: Text

    private static func text(_ string: String, font: UIFont, color: UIColor, alignment: NSTextAlignment = .left) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = alignment
        paragraph.lineBreakMode = .byWordWrapping
        return NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color, .paragraphStyle: paragraph])
    }

    private static func measure(_ string: NSAttributedString, width: CGFloat) -> CGFloat {
        let size = CGSize(width: width, height: .greatestFiniteMagnitude)
        return string.boundingRect(with: size, options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil).height.rounded(.up)
    }

    /// „Taskpilot-Haushalt-2026-12-22.pdf“ – ohne Zeichen, die Dateinamen stören.
    private static func fileName(title: String, now: Date) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: " -_"))
        let clean = String(title.unicodeScalars.filter { allowed.contains($0) }.map(Character.init)).trimmingCharacters(in: .whitespaces)
        let c = AppFormat.calendar.dateComponents([.year, .month, .day], from: now)
        let day = String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
        let name = clean.isEmpty || clean == AppInfo.name ? AppInfo.name : "\(AppInfo.name) \(clean)"
        return "\(name) \(day).pdf".replacingOccurrences(of: " ", with: "-")
    }
}
