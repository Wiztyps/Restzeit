# Restzeit

Restzeit ist eine iPhone-App, die zeigt, wie viel Zeit bis zu einem Termin bleibt – für einmalige und
wiederkehrende Ereignisse und Aufgaben. Aufgaben, die nicht rechtzeitig erledigt werden, bleiben offen,
bis du sie abhakst. Bei Bedarf beginnt das Intervall erst ab dem Tag der Erledigung neu.

**Stand:** Die Kernlogik (Termine, Wiederholungen, Texte, Kalenderdateien, Sicherung, Statistik,
Erinnerungen) ist mit 56 Unit-Tests abgesichert. App und Widgets sind auf Syntax und Schnittstellen
geprüft, wurden aber noch nicht mit Xcode auf einem Mac gebaut. Treten beim ersten Bauen Fehler auf,
zeigt Xcode sie direkt an der betroffenen Stelle an.

---

## Funktionen

**Restzeiten**
- Countdown in Tagen („In 12 Tagen“) oder als Jahre, Monate, Tage („In 1 Jahr, 2 Monaten und 3 Tagen“).
- Mit Uhrzeit: laufender Countdown am Tag selbst.
- **Aufgaben** werden abgehakt. Was am Termin nicht erledigt ist, bleibt als *überfällig* stehen, bis es erledigt ist.
- **Ereignisse** (Geburtstage, Urlaub, Jahrestage) zählen bis zum Termin herunter und danach hoch („vor 12 Tagen“). Jährliche Ereignisse zählen die Jahre mit („Zum 40. Mal“).
- Wiederholung in Tagen, Wochen, Monaten oder Jahren, mit beliebigem Intervall (z. B. alle 18 Monate):
  - **Fester Rhythmus**: Die Termine folgen einem Plan, z. B. immer am 1. des Monats.
  - **Ab Erledigung**: Der nächste Termin wird ab dem Tag der Erledigung berechnet. Wer den Wasserfilter
    3 Wochen zu spät wechselt, bekommt den nächsten Termin 3 Monate *nach dem Wechsel*.
- Erledigen (auch rückwirkend), Überspringen, Verschieben, Rückgängig machen, Verlauf mit Pünktlichkeit.

**Überblick und Auswertung**
- Übersicht nach Dringlichkeit (Angeheftet, Überfällig, Heute, Morgen, nächste 7 und 30 Tage, Später, Vergangen) mit Suche und Filtern nach Art und Kategorie.
- Monatskalender mit allen Terminen und Erledigungen.
- Statistik: Kennzahlen (offen, überfällig, nächste 7 Tage, erledigt, Pünktlichkeit, Ø Verspätung) und Diagramme
  (anstehend pro Woche, Erledigungen pro Monat, Kategorien, häufig verspätete Aufgaben). Die Diagramme lassen sich auch als Tabelle anzeigen.

**Kalender**
- Übernahme aus allen Kalendern, die auf dem iPhone eingerichtet sind: iCloud, Google, Outlook/Exchange, Yahoo, CalDAV.
- Übernahme aus Apple Erinnerungen (werden zu Aufgaben).
- Kalenderdateien (.ics) und Abo-Adressen, z. B. die „Privatadresse im iCal-Format“ eines Google-Kalenders.
- Bereits übernommene Termine werden erkannt. Umgekehrt trägt „In Kalender eintragen“ einen Eintrag in den iOS-Kalender ein.

**Widgets** für Home-Bildschirm und Sperrbildschirm, Aufgaben lassen sich direkt im Widget abhaken.

**Mitteilungen** mit Vorlaufzeiten pro Eintrag, täglicher Erinnerung bei Überfälligkeit, optionaler Tagesübersicht,
Zahl am App-Symbol und den Aktionen „Erledigt“ und „Morgen erinnern“.

**Siri und Kurzbefehle**: „Was steht an in Restzeit“, „Erledige *Eintrag* in Restzeit“, „Öffne *Eintrag* in Restzeit“.

**Datensicherung**: iCloud-Synchronisierung, automatische Sicherung in einen Ordner (z. B. iCloud Drive),
Export und Wiederherstellung als Datei, CSV-Export. Details unten.

**Datenschutz**: Keine Konten, keine Werbung, kein Tracking, keine Analyse-Dienste.

---

## Voraussetzungen

- Mac mit **Xcode 26** oder neuer (App Store Connect nimmt seit dem 28. April 2026 nur noch Uploads aus Xcode 26 oder neuer an)
- iPhone mit **iOS 18** oder neuer
- Eine Apple-ID. Zum Ausprobieren reicht ein kostenloser Account. Für iCloud-Synchronisierung und den App Store
  ist das kostenpflichtige **Apple Developer Program** nötig.

| | Kostenloser Account | Apple Developer Program |
|---|---|---|
| App auf eigenem iPhone | ja, läuft aber nach **7 Tagen** ab (aus Xcode neu starten) | ja, 1 Jahr gültig |
| Widgets mit Daten (App Group) | nicht sicher. Scheitert das Signieren, `RZ_ENABLE_APP_GROUP = NO` (Widgets zeigen dann nur einen Hinweis) | ja |
| iCloud-Synchronisierung | nein | ja (`RZ_ENABLE_CLOUDKIT = YES`) |
| Automatische Sicherung in iCloud Drive | ja | ja |
| TestFlight und App Store | nein | ja |

**Kostenlos und ohne eigenen Mac** aufs eigene iPhone: GitHub baut die App (`.github/workflows/ipa.yml`),
SideStore installiert sie mit einem kostenlosen Apple Account. Schritt für Schritt in
[`docs/Kostenlos-aufs-iPhone.md`](docs/Kostenlos-aufs-iPhone.md).

---

## Schnellstart

1. Ordner entpacken und **`Restzeit.xcodeproj`** in Xcode öffnen. Xcode lädt das lokale Paket `RestzeitCore` automatisch.
2. **`Config/Restzeit.xcconfig`** öffnen und `RZ_BUNDLE_PREFIX` auf eine eigene Kennung setzen, z. B. `de.deinname`.
   Der Platzhalter `com.example` lässt sich nicht signieren.
3. **Team wählen**: Projekt „Restzeit“ → Target **Restzeit** → *Signing & Capabilities* → *Team*.
   Dasselbe für das Target **RestzeitWidgets**. Alternativ die Team-ID in der xcconfig bei `DEVELOPMENT_TEAM` eintragen.
   Das ist dauerhafter, falls das Projekt später mit XcodeGen neu erzeugt wird.
4. iPhone per Kabel verbinden, oben als Ziel auswählen und **⌘R** drücken.
5. Beim ersten Mal auf dem iPhone:
   - *Einstellungen → Datenschutz & Sicherheit → Entwicklermodus* einschalten (Neustart nötig).
   - Mit kostenlosem Account: *Einstellungen → Allgemein → VPN & Geräteverwaltung* → dem Entwickler vertrauen.

Beim ersten Start fragt die App nach Mitteilungen. Danach startest du mit Beispielen, leer oder aus einer
vorhandenen Sicherung. Beispiele lassen sich später in den Einstellungen wieder entfernen.

### Schalter in `Config/Restzeit.xcconfig`

| Einstellung | Standard | Bedeutung |
|---|---|---|
| `RZ_BUNDLE_PREFIX` | `com.example` | Präfix aller Kennungen. Daraus entstehen App `‹Präfix›.restzeit`, Widgets `‹Präfix›.restzeit.widgets`, App Group `group.‹Präfix›.restzeit` und iCloud-Container `iCloud.‹Präfix›.restzeit`. |
| `DEVELOPMENT_TEAM` | leer | Team-ID. Alternativ das Team in Xcode wählen. |
| `RZ_ENABLE_APP_GROUP` | `YES` | Gemeinsamer Speicher für App und Widgets. Scheitert das Signieren daran (kann bei kostenlosen Accounts passieren), auf `NO` stellen. Die App läuft dann normal, die Widgets zeigen aber nur einen Hinweis. |
| `RZ_ENABLE_CLOUDKIT` | `NO` | iCloud-Synchronisierung über CloudKit. Nur mit Developer Program. |
| `MARKETING_VERSION` | `1.0` | Versionsnummer im App Store. Für jedes Update erhöhen. Nur hier ändern, nicht im Reiter *General*, sonst unterscheiden sich App und Widgets. |
| `CURRENT_PROJECT_VERSION` | `1` | Build-Nummer. Xcode zählt sie beim Hochladen normalerweise selbst hoch. |

**iCloud einschalten:** `RZ_ENABLE_CLOUDKIT = YES` setzen und neu bauen. Meldet Xcode, dass App Group oder Container fehlen:
auf [developer.apple.com/account](https://developer.apple.com/account) unter *Certificates, IDs & Profiles → Identifiers → „+“*
die App Group `group.‹Präfix›.restzeit` und den iCloud-Container `iCloud.‹Präfix›.restzeit` anlegen, dann in Xcode *Try Again*
(Details in [`docs/Launch-Anleitung.md`](docs/Launch-Anleitung.md), Phase 4).
Lässt sich die iCloud-Datenbank beim Start nicht einrichten, arbeitet die App mit der lokalen Datenbank weiter.
Den Status zeigt *Einstellungen → Datensicherung & iCloud*.

---

## Kalender anbinden

Restzeit liest die Kalender, die in iOS eingerichtet sind. Zugangsdaten bekommt die App dabei nie zu sehen.

**Apple / iCloud:** Ist bereits da.

**Google:**
1. iPhone: *Einstellungen → Apps → Kalender → Kalenderaccounts → Account hinzufügen → Google* und anmelden.
2. In Restzeit: *Hinzufügen (+) → Aus Kalender übernehmen → Termine aus Kalendern*, Kalender auswählen, Termine markieren, übernehmen.

**Outlook / Exchange / Yahoo / andere:** Genauso als Account unter *Kalenderaccounts* hinzufügen (bei „Andere“: CalDAV).

**Ohne Account (Abo-Adresse):** Im Browser unter *Google Kalender → Einstellungen → Kalender auswählen → Kalender integrieren*
die **„Privatadresse im iCal-Format“** kopieren. In Restzeit unter *Aus Kalender übernehmen → Kalenderdatei oder Abo-Adresse* einfügen.
Die Adresse bleibt nur auf dem Gerät gespeichert.

**Kalenderdatei:** .ics-Datei (z. B. Ticket-Anhang) in Mail oder Dateien öffnen, *Teilen → Restzeit*, oder in der App über *Datei auswählen*.

**Erinnerungen:** *Aus Kalender übernehmen → Erinnerungen*. Erinnerungen werden zu Aufgaben.

Gut zu wissen:
- Übernommene Termine sind Kopien. Änderungen im Kalender werden nicht automatisch nachgezogen.
- Beim Übernehmen lässt sich festlegen, ob Termine zu Aufgaben oder Ereignissen werden, und in welche Kategorie.
- Einfache Wiederholungen (täglich, wöchentlich, monatlich, jährlich) bleiben erhalten. Komplexe Regeln, z. B. „jeden 2. Dienstag“, werden vereinfacht und so gekennzeichnet.

---

## Widgets

| Widget | Home-Bildschirm | Sperrbildschirm | Einstellbar |
|---|---|---|---|
| **Countdown**: ein Eintrag | klein, mittel | rund (mit Fortschrittsring), rechteckig, Zeile über der Uhr | Eintrag. Ohne Auswahl der angeheftete bzw. nächste Eintrag. |
| **Anstehend**: Liste | klein, mittel, groß | rechteckig | Kategorie, nur Aufgaben oder nur Ereignisse |
| **Überblick**: Zahlen | klein | rund, rechteckig, Zeile | – |

- **Home-Bildschirm:** Lange auf eine freie Stelle drücken → *Bearbeiten → Widget hinzufügen* → „Restzeit“.
- **Sperrbildschirm:** Sperrbildschirm gedrückt halten → *Anpassen → Sperrbildschirm* → auf den Widget-Bereich tippen.
- **Anpassen:** Widget lange drücken → *Widget bearbeiten*.
- **Abhaken im Widget:** Das Häkchen erscheint sofort. Den Verlauf, den nächsten Termin und neue Erinnerungen
  übernimmt die App beim nächsten Öffnen oder bei der nächsten Hintergrundaktualisierung.

---

## Datensicherung und Wiederherstellung

iOS löscht beim Entfernen einer App alle ihre Daten. Restzeit bietet deshalb mehrere Wege, die Daten außerhalb
der App aufzubewahren. Einstellbar unter *Einstellungen → Datensicherung & iCloud*.

1. **iCloud-Synchronisierung** (mit `RZ_ENABLE_CLOUDKIT = YES` und Developer Program): Die Daten liegen in deiner
   privaten iCloud-Datenbank. Nach einer Neuinstallation mit derselben Apple-ID kommen sie von selbst zurück.
2. **Automatische Sicherung in einen Ordner** (funktioniert auch ohne Developer Program): Ordner auswählen,
   am besten in **iCloud Drive**. Restzeit legt dort täglich oder wöchentlich eine Sicherungsdatei ab. Die letzten 14 bleiben erhalten.
   Gesichert wird beim Öffnen der App und bei Hintergrundaktualisierungen, sobald eine Sicherung fällig ist.
3. **Manuell:** *Sicherung exportieren …* speichert eine JSON-Datei mit allen Einträgen, Kategorien und dem Verlauf.
   *Als Tabelle exportieren (CSV)* erzeugt eine Datei für Numbers oder Excel.
4. **Wiederherstellen:** *Sicherung wiederherstellen …* (auch direkt beim ersten Start nach einer Neuinstallation). Zur Wahl stehen
   - **Zusammenführen**: Fehlende Einträge werden ergänzt, vorhandene nur aktualisiert, wenn die Sicherung neuer ist.
   - **Ersetzen**: Alle aktuellen Daten werden durch die Sicherung ersetzt.
   Vorher zeigt die App, was sich ändert.

> Ohne iCloud-Synchronisierung und ohne Sicherungsdatei sind die Daten nach dem Löschen der App verloren.
> Die automatische Sicherung in iCloud Drive ist deshalb die einfachste Absicherung.

---

## Veröffentlichen (Checkliste)

Die ausführliche Schritt-für-Schritt-Anleitung steht in [`docs/Launch-Anleitung.md`](docs/Launch-Anleitung.md),
fertige Texte für den App Store in [`docs/AppStore-Texte.md`](docs/AppStore-Texte.md). Kurzfassung:

1. **Apple Developer Program** beitreten.
2. **Eindeutige Kennung:** `RZ_BUNDLE_PREFIX` auf eine eigene Kennung setzen, am besten die eigene Domain rückwärts (`de.meinedomain`).
   Bundle-IDs lassen sich nach der Veröffentlichung nicht mehr ändern.
3. **iCloud** (optional, empfohlen): `RZ_ENABLE_CLOUDKIT = YES`. Vor der Veröffentlichung im Build aus Xcode
   *Einstellungen → Datensicherung & iCloud → Entwicklung → iCloud-Schema anlegen* tippen. Das legt alle Datentypen und
   Felder in der Development-Umgebung an, auch Felder, die beim Testen leer geblieben sind. Danach im
   [CloudKit-Dashboard](https://icloud.developer.apple.com) das Schema mit *Deploy Schema Changes* nach **Production** übertragen.
   Ohne diesen Schritt synchronisiert die App-Store-Version nicht.
4. **App Store Connect:** App anlegen. Der Name „Restzeit“ ist dort eventuell schon vergeben, dann einen Zusatz wählen.
   Kategorie *Produktivität*.
5. **Datenschutz:**
   - Angabe zur Datenerfassung: **„Keine Daten erfasst“**. Das gilt, solange keine Analyse-, Werbe- oder Absturzdienste von Drittanbietern eingebaut werden.
   - **Datenschutzerklärung (URL)** ist Pflicht. Eine Vorlage liegt in [`docs/Datenschutz.md`](docs/Datenschutz.md).
     Sie lässt sich z. B. über GitHub Pages veröffentlichen.
   - Das Privacy Manifest (`PrivacyInfo.xcprivacy`) liegt für App und Widgets bereits bei.
6. **Export-Compliance:** `ITSAppUsesNonExemptEncryption = NO` ist in der `Info.plist` gesetzt.
7. **Version:** `MARKETING_VERSION` (z. B. 1.0) und `CURRENT_PROJECT_VERSION` (Build-Nummer) in `Config/Restzeit.xcconfig`.
   Die Build-Nummer muss bei jedem Upload steigen. Xcode erledigt das beim Hochladen normalerweise selbst.
8. **Screenshots** in den Größen, die App Store Connect verlangt, dazu Beschreibung, Schlüsselwörter, Support-URL und Altersfreigabe.
9. **Hochladen:** In Xcode *Product → Archive → Distribute App → App Store Connect*. Danach mit **TestFlight** testen.
10. **Spätere Änderungen am Datenmodell:** Eine neue Schema-Version anlegen (`RestzeitSchemaV2` neben `RestzeitSchemaV1` in
    `App/Data/Models.swift`) und einen Migrationsplan ergänzen. Mit iCloud nur Felder **hinzufügen**, nie umbenennen oder löschen.
    Danach Schritt 3 wiederholen (Schema anlegen und nach Production übertragen), bevor das Update erscheint.

---

## Tests

- **Kernlogik:** Im Terminal
  ```bash
  cd Packages/RestzeitCore && swift test
  ```
  oder in Xcode mit **⌘U** (Schema „Restzeit“). Die Tests laufen auch ohne iPhone und unter Linux.
- **Widgets ausprobieren:** Schema **„RestzeitWidgets“** wählen und starten. Fragt Xcode nach einer App, „Restzeit“ wählen.

## Projekt neu erzeugen (nur bei Bedarf)

Das fertige `Restzeit.xcodeproj` liegt bei. Wer Dateien hinzufügt oder Einstellungen in `project.yml` ändert, kann das
Projekt mit [XcodeGen](https://github.com/yonaskolb/XcodeGen) neu erzeugen:

```bash
brew install xcodegen
```

```bash
xcodegen generate
```

Dateien lassen sich aber auch ganz normal in Xcode hinzufügen.

---

## Projektaufbau

```
Restzeit/
├── App/                        iPhone-App
│   ├── RestzeitApp.swift       Einstieg, Hintergrundaktualisierung, Mitteilungs-Aktionen
│   ├── Data/                   SwiftData-Modell (CloudKit-tauglich), Datenbank, Aktionen (Erledigen, Verschieben …)
│   ├── Services/               Mitteilungen, Kalender-Import, Kalenderdateien, Sicherung, Einstellungen
│   ├── Intents/                Siri und Kurzbefehle
│   ├── Views/                  Übersicht, Kalender, Statistik, Detail, Editor, Import, Einstellungen, Einführung
│   ├── Entitlements/           Berechtigungen (App Group, iCloud), je nach Schalter in der xcconfig
│   ├── Assets.xcassets         App-Symbol (hell, dunkel, getönt) und Akzentfarbe
│   ├── Info.plist
│   └── PrivacyInfo.xcprivacy
├── Widgets/                    Widget-Erweiterung (Countdown, Anstehend, Überblick)
├── Shared/                     Von App und Widgets gemeinsam genutzt (App Group, Formatierung, Farben, App Intents)
├── Packages/RestzeitCore/      Plattformunabhängige Kernlogik mit Unit-Tests
│   ├── Sources/RestzeitCore/   Termine und Wiederholungen, deutsche Texte, Kalenderdateien (ICS), Sicherung,
│   │                           Statistik, Erinnerungsplanung, Widget-Daten, Symbolvorschläge
│   └── Tests/                  56 Tests
├── Config/Restzeit.xcconfig    Eigene Einstellungen (Kennung, Team, App Group, iCloud, Version)
├── .github/workflows/ipa.yml   GitHub baut bei jedem Code-Push eine IPA-Datei (für SideStore)
├── docs/
│   ├── Kostenlos-aufs-iPhone.md  Ohne Developer Program und ohne Mac aufs eigene iPhone
│   ├── Launch-Anleitung.md     Veröffentlichen Schritt für Schritt
│   ├── AppStore-Texte.md       Texte für App Store Connect zum Kopieren
│   └── Datenschutz.md          Vorlage für die Datenschutzerklärung
├── project.yml                 XcodeGen-Beschreibung des Projekts
└── Restzeit.xcodeproj          Fertiges Xcode-Projekt
```

**Begriffe im Code:**
- *Aufgabe* (`task`) und *Ereignis* (`event`) sind die beiden Arten von Einträgen.
- *Wiederholung*: `once` (einmalig), `fixed` (fester Rhythmus), `afterCompletion` (ab Erledigung).
- Der App-interne Link `restzeit://item/‹ID›` öffnet einen Eintrag (wird von Widgets und Mitteilungen genutzt).

## Bekannte Grenzen

- Nur iPhone, Hochformat. Kein eigenes iPad- oder Mac-Layout.
- Der Kalender-Import ist eine einmalige Übernahme, keine laufende Synchronisierung.
- Im Widget abgehakte Aufgaben verarbeitet die App vollständig erst beim nächsten Öffnen oder bei der nächsten Hintergrundaktualisierung.
- Hintergrundaktualisierungen plant iOS selbst. Wie oft sie stattfinden, hängt von der Nutzung ab.
