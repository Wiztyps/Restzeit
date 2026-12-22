import Foundation
import RestzeitCore
import SwiftData

/// Lädt iCalendar-Dateien (.ics) aus Dateien oder Abo-Adressen (z. B. Google „Privatadresse im iCal-Format“).
enum ICSImportService {
    enum ImportError: LocalizedError {
        case invalidURL
        case unreadable
        case noEvents

        var errorDescription: String? {
            switch self {
            case .invalidURL: return L("Die Adresse ist ungültig.", "This address is not valid.")
            case .unreadable: return L("Die Datei konnte nicht gelesen werden.", "The file could not be read.")
            case .noEvents: return L("In der Datei wurden keine Termine gefunden.", "No events were found in this file.")
            }
        }
    }

    /// Wandelt „webcal://“ in „https://“ um und prüft die Adresse.
    static func normalizedURL(from text: String) -> URL? {
        var value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.lowercased().hasPrefix("webcal://") {
            value = "https://" + value.dropFirst("webcal://".count)
        }
        guard let url = URL(string: value), let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http", url.host != nil else { return nil }
        return url
    }

    static func loadRemote(_ url: URL) async throws -> String {
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw ImportError.unreadable
        }
        return try decode(data)
    }

    static func loadFile(_ url: URL) throws -> String {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        return try decode(try Data(contentsOf: url))
    }

    private static func decode(_ data: Data) throws -> String {
        if let text = String(data: data, encoding: .utf8) { return text }
        if let text = String(data: data, encoding: .isoLatin1) { return text }
        throw ImportError.unreadable
    }

    static func candidates(fromICS text: String, sourceName: String, now: Date = .now) throws -> [ImportCandidate] {
        let calendar = AppFormat.calendar
        let events = ICSParser.parse(text, calendar: calendar, now: now)
        guard !events.isEmpty else { throw ImportError.noEvents }
        return events
            .map { $0.candidate(sourceName: sourceName, now: now, calendar: calendar) }
            .sorted { $0.nextDate < $1.nextDate }
    }
}

/// Übernimmt ausgewählte Termine als Einträge.
@MainActor
enum ImportService {
    /// Kennungen bereits importierter Termine.
    static func importedIdentifiers(in context: ModelContext) -> Set<String> {
        let items = (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? []
        return Set(items.compactMap(\.sourceIdentifier))
    }

    @discardableResult
    static func importCandidates(
        _ candidates: [ImportCandidate],
        kindOverride: ItemKind?,
        category: ItemCategory?,
        context: ModelContext
    ) -> Int {
        let now = Date.now
        let calendar = AppFormat.calendar
        for candidate in candidates {
            let kind = kindOverride ?? candidate.suggestedKind
            let schedule = candidate.schedule(as: kind, now: now, calendar: calendar)
            let item = CountdownItem(
                title: candidate.title,
                schedule: schedule,
                notes: candidate.combinedNotes,
                symbolName: SymbolGuesser.symbol(for: candidate.title, kind: kind),
                colorHex: category == nil ? candidate.colorHex : nil,
                reminderOffsets: AppSettings.defaultOffsets(isAllDay: candidate.isAllDay)
            )
            item.sourceIdentifier = candidate.id
            item.sourceName = candidate.sourceName
            item.location = candidate.location ?? ""
            item.durationMinutes = candidate.durationMinutes
            context.insert(item)
            item.category = category
        }
        ItemActions.save(context)
        return candidates.count
    }
}
