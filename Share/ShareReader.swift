import Contacts
import Foundation
import ImageIO
import PDFKit
import RestzeitCore
import UIKit
import UniformTypeIdentifiers
import Vision

/// Liest, was eine andere App über „Teilen“ mitgibt, und macht Entwürfe daraus.
///
/// Alles passiert auf dem iPhone. Aus Bildern und PDF wird nur der Text gelesen, die Datei selbst wird nicht übernommen.
@MainActor
struct ShareReader {
    private var title = ""
    private var link = ""
    private var details = ""
    private var texts: [String] = []
    private var pageData: [String] = []
    private var fileNames: [String] = []
    /// Eindeutig Erkanntes aus Kalenderdateien und Visitenkarten.
    private var finished: [ParsedEntry] = []

    static func entries(from items: [NSExtensionItem]) async -> [ParsedEntry] {
        var reader = ShareReader()
        for item in items { await reader.read(item) }
        return reader.result(now: .now, calendar: AppFormat.calendar)
    }

    // MARK: Einlesen

    private mutating func read(_ item: NSExtensionItem) async {
        for provider in item.attachments ?? [] { await read(provider) }
        let caption = (item.attributedTitle?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let content = (item.attributedContentText?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if title.isEmpty { title = caption }
        guard !content.isEmpty, !texts.contains(content), content != title else { return }
        if title.isEmpty && !link.isEmpty && !content.contains("\n") {
            // Safari und andere Browser legen hier den Seitentitel ab.
            title = content
        } else {
            texts.append(content)
        }
    }

    private mutating func read(_ provider: NSItemProvider) async {
        func has(_ type: UTType) -> Bool { provider.hasItemConformingToTypeIdentifier(type.identifier) }
        let calendarFile = "com.apple.ical.ics"

        if has(.propertyList) {
            if let page = await SharedPage.load(from: provider) { apply(page) }
        } else if provider.hasItemConformingToTypeIdentifier(calendarFile) {
            if let data = await Self.data(provider, calendarFile) { readCalendar(data, name: provider.suggestedName) }
        } else if has(.vCard) {
            if let data = await Self.data(provider, UTType.vCard.identifier) { readContacts(data) }
        } else if has(.pdf) {
            if let data = await Self.data(provider, UTType.pdf.identifier) { await readPDF(data, name: provider.suggestedName) }
        } else if has(.image) {
            if let data = await Self.data(provider, UTType.image.identifier) { await readImage(data) }
        } else if has(.fileURL) {
            await readFile(provider)
        } else if has(.url) {
            if let url = await Self.url(provider), link.isEmpty { link = url.absoluteString }
        } else if has(.text) {
            if let text = await Self.string(provider) { add(text) }
        } else if let name = provider.suggestedName {
            fileNames.append(name)
        }
    }

    private mutating func apply(_ page: SharedPage) {
        if !page.title.isEmpty { title = page.title }
        if !page.url.isEmpty { link = page.url }
        details = page.description
        pageData = page.data
        add(page.selection)
    }

    private mutating func add(_ text: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !clean.isEmpty && !texts.contains(clean) { texts.append(String(clean.prefix(20_000))) }
    }

    /// Dateien aus „Dateien“ oder Mail. Entscheidend ist die Endung.
    private mutating func readFile(_ provider: NSItemProvider) async {
        guard let url = await Self.url(provider) else { return }
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        let name = url.deletingPathExtension().lastPathComponent
        guard let data = try? Data(contentsOf: url) else {
            fileNames.append(name)
            return
        }
        switch url.pathExtension.lowercased() {
        case "ics", "ical", "ifb": readCalendar(data, name: name)
        case "vcf": readContacts(data)
        case "pdf": await readPDF(data, name: name)
        case "jpg", "jpeg", "png", "heic", "heif", "gif", "webp", "tif", "tiff": await readImage(data)
        case "txt", "md", "csv", "eml":
            add(String(decoding: data, as: UTF8.self))
        case "htm", "html":
            add(WebEvent.plainText(String(decoding: data, as: UTF8.self)))
        default: fileNames.append(name)
        }
    }

    private mutating func readCalendar(_ data: Data, name: String?) {
        let now = Date.now, calendar = AppFormat.calendar
        let events = ICSParser.parse(String(decoding: data, as: UTF8.self), calendar: calendar, now: now)
            .map { $0.candidate(sourceName: name ?? "", now: now, calendar: calendar).parsedEntry }
        let today = calendar.startOfDay(for: now)
        let upcoming = events.filter { ($0.date ?? now) >= today }
        finished += (upcoming.isEmpty ? events : upcoming).sorted { ($0.date ?? now) < ($1.date ?? now) }.prefix(200)
    }

    private mutating func readContacts(_ data: Data) {
        for contact in ((try? CNContactVCardSerialization.contacts(with: data)) ?? []).prefix(20) {
            let person = [contact.givenName, contact.familyName].filter { !$0.isEmpty }.joined(separator: " ")
            let name = person.isEmpty ? contact.organizationName : person
            var entry = ParsedEntry(title: name)
            entry.contact = contact.phoneNumbers.first?.value.stringValue ?? contact.emailAddresses.first.map { String($0.value) } ?? ""
            if let address = contact.postalAddresses.first?.value {
                let city = [address.postalCode, address.city].filter { !$0.isEmpty }.joined(separator: " ")
                // Orte aus „Karten“ kommen ebenfalls als Visitenkarte.
                entry.location = [person.isEmpty ? name : "", address.street, city].filter { !$0.isEmpty }.joined(separator: ", ")
            }
            finished.append(entry)
        }
    }

    private mutating func readPDF(_ data: Data, name: String?) async {
        if title.isEmpty, let name { title = name }
        add(await Task.detached(priority: .userInitiated) { ContentText.pdf(data) }.value)
    }

    private mutating func readImage(_ data: Data) async {
        add(await Task.detached(priority: .userInitiated) { ContentText.image(data) }.value)
    }

    // MARK: Auswerten

    private func result(now: Date, calendar: Calendar) -> [ParsedEntry] {
        if !finished.isEmpty {
            return finished.map { entry in
                var entry = entry
                if entry.link.isEmpty { entry.link = link }
                return entry
            }
        }
        let events = WebEvent.entries(jsonLD: pageData, link: link, now: now, calendar: calendar)
        if !events.isEmpty { return Array(events.prefix(30)) }

        let text = texts.isEmpty ? details : texts.joined(separator: "\n")
        guard !text.isEmpty || !title.isEmpty || !link.isEmpty else {
            return [ParsedEntry(title: fileNames.first ?? "")]
        }
        var entry = SmartParser.document(
            text, title: title.isEmpty ? nil : title, link: link.isEmpty ? nil : link, now: now, calendar: calendar
        )
        if text.isEmpty && title.isEmpty {
            // Nur eine Adresse: Der Name der Seite ist besser als „Geteilter Inhalt“.
            entry.title = URL(string: link)?.host?.replacingOccurrences(of: "www.", with: "") ?? link
        }
        return [entry]
    }

    // MARK: Laden

    private static func data(_ provider: NSItemProvider, _ type: String) async -> Data? {
        await withCheckedContinuation { continuation in
            _ = provider.loadDataRepresentation(forTypeIdentifier: type) { data, _ in continuation.resume(returning: data) }
        }
    }

    private static func string(_ provider: NSItemProvider) async -> String? {
        if provider.canLoadObject(ofClass: String.self) {
            return await withCheckedContinuation { continuation in
                _ = provider.loadObject(ofClass: String.self) { text, _ in continuation.resume(returning: text) }
            }
        }
        return await data(provider, UTType.text.identifier).map { String(decoding: $0, as: UTF8.self) }
    }

    private static func url(_ provider: NSItemProvider) async -> URL? {
        guard provider.canLoadObject(ofClass: URL.self) else { return nil }
        return await withCheckedContinuation { continuation in
            _ = provider.loadObject(ofClass: URL.self) { url, _ in continuation.resume(returning: url) }
        }
    }
}

/// Ergebnis von `SharePage.js`.
private struct SharedPage: Sendable {
    var title = ""
    var url = ""
    var selection = ""
    var description = ""
    var data: [String] = []

    static func load(from provider: NSItemProvider) async -> SharedPage? {
        guard let item = try? await provider.loadItem(forTypeIdentifier: UTType.propertyList.identifier),
              let results = (item as? NSDictionary)?[NSExtensionJavaScriptPreprocessingResultsKey] as? NSDictionary else { return nil }
        func text(_ key: String) -> String { (results[key] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }
        return SharedPage(
            title: text("title"), url: text("url"), selection: text("selection"), description: text("description"),
            data: results["data"] as? [String] ?? []
        )
    }
}

/// Text aus Bildern und PDF-Dateien.
enum ContentText {
    static func image(_ data: Data) -> String {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return "" }
        // Erweiterungen dürfen nur wenig Speicher belegen, deshalb große Fotos gleich verkleinert öffnen.
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 2200
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return "" }
        return recognize(image)
    }

    static func pdf(_ data: Data) -> String {
        guard let document = PDFDocument(data: data) else { return "" }
        let text = (0..<min(5, document.pageCount))
            .compactMap { document.page(at: $0)?.string }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count < 20, let page = document.page(at: 0) else { return text }
        // Gescannte Seite ohne Text
        return page.thumbnail(of: CGSize(width: 1600, height: 2200), for: .mediaBox).cgImage.map(recognize) ?? text
    }

    private static func recognize(_ image: CGImage) -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = L10n.language == .de ? ["de-DE", "en-US"] : ["en-US", "de-DE"]
        try? VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }
}
