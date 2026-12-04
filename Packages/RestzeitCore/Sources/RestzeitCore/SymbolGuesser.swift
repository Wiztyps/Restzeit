import Foundation

/// Schlägt anhand des Titels ein passendes Symbol vor (beim Anlegen und beim Kalender-Import).
///
/// Regeln:
/// - Das längste passende Stichwort gewinnt („Tierarzt“ vor „Arzt“, „Operation“ vor „Oper“).
/// - Bei gleicher Länge gewinnt die weiter oben stehende Regel.
/// - Stichwörter mit bis zu drei Zeichen zählen nur am Wortanfang („Uni“, aber nicht „Juni“).
/// - Längere Stichwörter dürfen mitten im Wort stehen – wichtig für zusammengesetzte
///   Wörter wie „Augenarzt“, „Handyvertrag“ oder „Kündigungsfrist“.
public enum SymbolGuesser {
    static let rules: [(keywords: [String], symbol: String)] = [
        (["geburtstag", "birthday", "bday"], "gift.fill"),
        (["hochzeit", "jahrestag", "jubiläum", "valentin", "anniversary"], "heart.fill"),
        (["urlaub", "reise", "flug", "ferien", "vacation", "trip"], "airplane"),
        (["zahnarzt", "arzt", "ärztin", "vorsorge", "impfung", "doctor", "termin beim",
          "operation", "krankenhaus", "klinik", "physio"], "cross.case.fill"),
        (["medikament", "tablette", "rezept"], "pills.fill"),
        (["tüv", "auto", "ölwechsel", "reifen", "inspektion", "werkstatt", "kfz"], "car.fill"),
        (["miete", "rechnung", "zahlung", "überweisung", "steuer", "versicherung", "rate", "beitrag"], "eurosign.circle.fill"),
        (["vertrag", "kündig", "abo", "frist", "antrag", "dokument", "ausweis", "pass",
          "reisepass", "führerschein", "garantie", "ablauf"], "doc.text.fill"),
        (["konzert", "festival", "musik", "oper"], "music.note"),
        (["prüfung", "klausur", "schule", "uni", "semester", "abgabe"], "graduationcap.fill"),
        (["sport", "training", "lauf", "marathon", "fitness", "gym", "karate", "yoga", "schwimm"], "figure.run"),
        (["meeting", "besprechung", "call", "team", "konferenz"], "person.2.fill"),
        (["filter", "wasser", "gießen", "pflanze", "garten", "rasen"], "drop.fill"),
        (["rauchmelder", "heizung", "wartung", "reparatur", "putz", "reinigung"], "wrench.and.screwdriver.fill"),
        (["hund", "katze", "tierarzt", "haustier"], "pawprint.fill"),
        (["party", "feier", "silvester", "fest"], "party.popper.fill"),
        (["weihnacht", "advent", "nikolaus"], "snowflake"),
        (["festplatte", "backup", "passwort", "computer", "laptop", "software"], "laptopcomputer")
    ]

    public static func symbol(for title: String, kind: ItemKind) -> String {
        let text = title.lowercased()
        let words = text.split { !$0.isLetter && !$0.isNumber }
        var best: (length: Int, symbol: String)?
        for rule in rules {
            for keyword in rule.keywords where matches(keyword, text: text, words: words) {
                if keyword.count > (best?.length ?? 0) {
                    best = (keyword.count, rule.symbol)
                }
            }
        }
        return best?.symbol ?? (kind == .task ? "checklist" : "calendar")
    }

    static func matches(_ keyword: String, text: String, words: [Substring]) -> Bool {
        if keyword.count <= 3 {
            return words.contains { $0.hasPrefix(keyword) }
        }
        return text.contains(keyword)
    }
}
