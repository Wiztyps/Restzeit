# Restzeit

Restzeit ist eine iPhone-App, die zeigt, wie viel Zeit bis zu einem Termin bleibt – für Aufgaben, Fristen und
Ereignisse, einmalig, wiederkehrend oder ganz ohne Termin. Was nicht rechtzeitig erledigt wird, bleibt offen, bis du
es abhakst. Auf Wunsch gleicht sich die App in beide Richtungen mit Kalender und Erinnerungen ab.

**Stand:** Version 1.0 ist seit dem 21. Dezember 2026 [im App Store](https://apps.apple.com/de/app/restzeit-t/id6848832170)
(dort heißt sie „Restzeit T-“). Version 1.1 entsteht im Zweig `version-1.1`. Ihre Kernlogik
(Termine, Wiederholungen, Texterkennung, Abgleich, Sicherung, Statistik) ist mit 111 Unit-Tests abgesichert. App,
Widgets und Teilen-Funktion baut GitHub zur Probe (siehe [Tests](#tests)).

---

## Funktionen

**Restzeiten**
- Countdown in Tagen („In 12 Tagen“) oder als Jahre, Monate, Tage („In 1 Jahr, 2 Monaten und 3 Tagen“), mit Uhrzeit
  am Tag selbst laufend.
- **Aufgaben** werden abgehakt. Was am Termin nicht erledigt ist, bleibt als *überfällig* stehen. Aufgaben gehen auch
  **ohne Termin**.
- **Ereignisse** (Geburtstage, Urlaub, Jahrestage) zählen bis zum Termin herunter und danach hoch. Jährliche zählen
  die Jahre mit („Zum 40. Mal“).
- Wiederholung in Tagen, Wochen, Monaten oder Jahren, mit beliebigem Intervall (z. B. alle 18 Monate):
  - **Fester Rhythmus**: Die Termine folgen einem Plan, z. B. immer am 1. des Monats.
  - **Ab Erledigung**: Der nächste Termin wird ab dem Tag der Erledigung berechnet. Wer den Wasserfilter 3 Wochen zu
    spät wechselt, bekommt den nächsten Termin 3 Monate *nach dem Wechsel*.
- Erledigen (auch rückwirkend), Überspringen, Verschieben, Rückgängig machen, Verlauf mit Pünktlichkeit.
- Felder für Ort, Link, Person oder Telefon, Dauer, Priorität, Unterliste und Notizen.

**Schnell eintragen**
- Ein Satz genügt: „Zahnarzt am 5. Januar 10 Uhr in der Kantstraße“ wird zu Titel, Datum, Uhrzeit und Ort (Deutsch und
  Englisch).
- Das Schreibfeld lässt sich beim Öffnen der App sofort zeigen (*Einstellungen → Darstellung*).
- **Einsprechen** über das Mikrofon, die Erkennung läuft auf dem iPhone. Ohne App geht es über Siri: „Neuer Eintrag in
  Restzeit“.
- **Teilen an Restzeit** aus anderen Apps: Text, Webseiten, Links, Bilder, PDF- und Kalenderdateien, Kontakte und Orte.
  Datum, Ort und Notiz füllt die App vor.
- Frisch Angelegtes steht zuerst oben und reiht sich beim Wechsel der Ansicht ein.

**Überblick und Auswertung**
- Übersicht in drei Ansichten: *Zeit* (nach Dringlichkeit), *Listen* (Kacheln und eigene Listen wie in der App
  Erinnerungen) und *Alles* (Aufgaben und Ereignisse in einer einzigen Liste), mit Suche und Filter.
- Monatskalender mit eigenen Terminen und auf Wunsch den Terminen aus iOS-Kalendern.
- Statistik für Woche, Monat und Jahr: Pünktlichkeit, Erledigtes im Verlauf, was in den nächsten Wochen ansteht.
- Liste als **PDF** (Menü „Mehr“ in Übersicht und Listen).

**Kalender und Erinnerungen** (Details unten)
- Abgleich in beide Richtungen, pro Kalender und Liste einzeln einschaltbar. Abgehakt in Restzeit heißt auch dort abgehakt.
- Einmaliger Import aus allen Kalendern in iOS (iCloud, Google, Outlook/Exchange, Yahoo, CalDAV), aus .ics-Dateien und Abo-Adressen.

**Aussehen**
- Acht Farbthemen (Standard: Marine), hell und dunkel. App-Symbol zur Wahl: Treppe, Uhr oder Schlange.
- Privat und Arbeit lassen sich trennen. „Arbeit“ zeigt die Einträge als schlichte Tabelle.
- Deutsch und Englisch, umschaltbar in den Einstellungen.
- „Hannahconda Beta“: Spielmodus mit Punkten und selbst festgelegten Belohnungen (*Einstellungen → Über Restzeit*, dort
  steht ein kleiner Tipp).

**Widgets** für Home-Bildschirm und Sperrbildschirm, Aufgaben lassen sich direkt im Widget abhaken.

**Mitteilungen** mit Vorlaufzeiten pro Eintrag, täglicher Erinnerung bei Überfälligkeit, optionaler Tagesübersicht,
Zahl am App-Symbol und den Aktionen „Erledigt“ und „Morgen erinnern“.

**Siri und Kurzbefehle**: „Neuer Eintrag in Restzeit“, „Was steht an in Restzeit“, „Erledige *Eintrag* in Restzeit“,
„Öffne *Eintrag* in Restzeit“.

**Datensicherung**: iCloud-Synchronisierung, automatische Sicherung (Ordner auf dem iPhone oder z. B. in iCloud Drive),
Export und Wiederherstellung als Datei, CSV-Export. Details unten.

**Datenschutz**: Keine Konten, keine Werbung, kein Tracking, keine Analyse-Dienste, kein eigener Server.

---

## Voraussetzungen

- Mac mit **Xcode 26** oder neuer (App Store Connect nimmt seit dem 28. April 2026 nur noch Uploads aus Xcode 26 oder neuer an)
- iPhone mit **iOS 18** oder neuer
- Eine Apple-ID. Zum Ausprobieren reicht ein kostenloser Account. Für iCloud-Synchronisierung und den App Store
  ist das kostenpflichtige **Apple Developer Program** nötig.

| | Kostenloser Account | Apple Developer Program |
|---|---|---|
| App auf eigenem iPhone | ja, läuft aber nach **7 Tagen** ab (aus Xcode neu starten) | ja, 1 Jahr gültig |
| Widgets mit Daten und Teilen an Restzeit (App Group) | nicht sicher. Scheitert das Signieren, `RZ_ENABLE_APP_GROUP = NO` (Widgets zeigen dann nur einen Hinweis, Teilen geht nicht) | ja |
| iCloud-Synchronisierung | nein | ja (`RZ_ENABLE_CLOUDKIT = YES`) |
| Automatische Sicherung in iCloud Drive | ja | ja |
| TestFlight und App Store | nein | ja |

**Kostenlos und ohne eigenen Mac** aufs eigene iPhone: GitHub baut die App (`.github/workflows/ipa.yml`),
SideStore installiert sie mit einem kostenlosen Apple Account. Schritt für Schritt in
[`docs/Kostenlos-aufs-iPhone.md`](docs/Kostenlos-aufs-iPhone.md).

---

## Schnellstart

1. Ordner entpacken und **`Restzeit.xcodeproj`** in Xcode öffnen. Xcode lädt das lokale Paket `RestzeitCore` automatisch.
2. Kennung und Team stehen in **`Config/Restzeit.xcconfig`** und sind schon eingetragen (`RZ_BUNDLE_PREFIX = kayu`).
   Wer das Projekt für sich kopiert, setzt dort eine eigene Kennung, z. B. `de.deinname`, und die eigene Team-ID bei
   `DEVELOPMENT_TEAM`.
3. **Signing prüfen**: Projekt „Restzeit“ → *Signing & Capabilities*. Bei allen drei Targets (**Restzeit**,
   **RestzeitWidgets**, **RestzeitShare**) steht dein Team und kein roter Fehler. Neue App-IDs legt Xcode selbst an.
4. iPhone per Kabel verbinden, oben als Ziel auswählen und **⌘R** drücken.
5. Beim ersten Mal auf dem iPhone:
   - *Einstellungen → Datenschutz & Sicherheit → Entwicklermodus* einschalten (Neustart nötig).
   - Mit kostenlosem Account: *Einstellungen → Allgemein → VPN & Geräteverwaltung* → dem Entwickler vertrauen.

Beim ersten Start wählst du, ob es mit Beispielen, mit verbundenem Kalender, leer oder aus einer Sicherung losgeht.
Beispiele lassen sich später in den Einstellungen wieder entfernen.

### Schalter in `Config/Restzeit.xcconfig`

| Einstellung | Standard | Bedeutung |
|---|---|---|
| `RZ_BUNDLE_PREFIX` | `kayu` | Präfix aller Kennungen. Daraus entstehen App `kayu.restzeit`, Widgets `kayu.restzeit.widgets`, Teilen-Funktion `kayu.restzeit.share`, App Group `group.kayu.restzeit` und iCloud-Container `iCloud.kayu.restzeit`. Seit dem ersten Upload fest. |
| `DEVELOPMENT_TEAM` | eingetragen | Team-ID. |
| `RZ_ENABLE_APP_GROUP` | `YES` | Gemeinsamer Speicher für App, Widgets und Teilen-Funktion. Scheitert das Signieren daran (kann bei kostenlosen Accounts passieren), auf `NO` stellen. Die App läuft dann normal, Widgets zeigen aber nur einen Hinweis, und das Teilen an Restzeit geht nicht. |
| `RZ_ENABLE_CLOUDKIT` | `YES` | iCloud-Synchronisierung über CloudKit. Nur mit Developer Program. |
| `MARKETING_VERSION` | `1.1` | Versionsnummer im App Store. Für jedes Update erhöhen. Nur hier ändern, nicht im Reiter *General*, sonst unterscheiden sich die Targets. |
| `CURRENT_PROJECT_VERSION` | `2` | Build-Nummer. Xcode zählt sie beim Hochladen normalerweise selbst hoch. |

**iCloud:** Meldet Xcode, dass App Group oder Container fehlen: auf
[developer.apple.com/account](https://developer.apple.com/account) unter *Certificates, IDs & Profiles → Identifiers → „+“*
die App Group und den iCloud-Container anlegen, dann in Xcode *Try Again*
(Details in [`docs/Launch-Anleitung.md`](docs/Launch-Anleitung.md), Phase 4).
Lässt sich die iCloud-Datenbank beim Start nicht einrichten, arbeitet die App mit der lokalen Datenbank weiter.
Den Stand zeigt *Einstellungen → Sicherung und iCloud*.

---

## Kalender und Erinnerungen

Restzeit arbeitet mit den Kalendern und Listen, die in iOS eingerichtet sind. Zugangsdaten bekommt die App dabei nie zu
sehen. **Google, Outlook, Exchange, Yahoo und andere** fügst du auf dem iPhone hinzu: *Einstellungen → Apps → Kalender →
Kalenderaccounts → Account hinzufügen*. Danach erscheinen sie in Restzeit.

### Abgleichen (in beide Richtungen)

*Einstellungen → Kalender und Erinnerungen.* Von Haus aus ist alles aus. Du entscheidest pro Liste und Kalender:

| | Wirkung |
|---|---|
| Erinnerungsliste **an** | Jede Erinnerung wird eine Aufgabe in einer gleichnamigen Liste. Anlegen, Ändern, Abhaken und Löschen wirken in beide Richtungen. |
| Kalender **Nur anzeigen** | Termine erscheinen im Kalender der App, ohne Einträge anzulegen. |
| Kalender **Abgleichen** | Termine werden Einträge mit Restzeit und umgekehrt. Kalender kennen kein „erledigt“, deshalb bekommen abgehakte Termine dort ein „✓“ vor den Titel. |

- Abgeglichen wird beim Öffnen der App, sofort bei Änderungen, solange sie offen ist, und gelegentlich im Hintergrund.
  Den Zeitpunkt im Hintergrund bestimmt iOS.
- Übernommen werden Termine der nächsten 6 Monate (einstellbar von 30 Tagen bis 1 Jahr).
- Doppelte Mitteilungen gibt es nicht: Bei abgeglichenen Einträgen melden sich Kalender und Erinnerungen selbst. Wer
  lieber von Restzeit erinnert wird, schaltet das dort ein.
- Beim Löschen fragt Restzeit, ob der Eintrag auch in Kalender oder Erinnerungen verschwinden soll. Fehlen auf einmal
  sehr viele Termine (z. B. weil ein Account abgemeldet wurde), fragt die App nach, bevor sie etwas löscht.
- Serien mit ungewöhnlichem Rhythmus (z. B. „jeden 2. Dienstag“) zeigt Restzeit an, ihre Regel ändert es nicht.

### Einmalig importieren

*Übersicht → Mehr (…) → Importieren* oder *Einstellungen → Importieren*: Termine aus Kalendern, Erinnerungen,
Kalenderdateien (.ics) oder Abo-Adressen auswählen und als Kopie übernehmen. Eine .ics-Datei öffnest du auch direkt aus
Mail oder Dateien mit *Teilen → Restzeit*.

**Abo-Adresse von Google:** Im Browser unter *Google Kalender → Einstellungen → Kalender auswählen → Kalender integrieren*
die „Privatadresse im iCal-Format“ kopieren und in Restzeit einfügen. Sie bleibt nur auf dem Gerät gespeichert.

Umgekehrt trägt *Mehr (…) → In Kalender eintragen* auf der Detailseite einen einzelnen Eintrag in den iOS-Kalender ein.

---

## Widgets

| Widget | Home-Bildschirm | Sperrbildschirm | Einstellbar |
|---|---|---|---|
| **Ablaufende Zeit**: Sanduhr, deren Sand ausläuft, am letzten Tag mit laufenden Stunden | klein, mittel, groß | rund, rechteckig, Zeile über der Uhr | Eintrag. Ohne Auswahl der angeheftete bzw. nächste. |
| **Countdown**: ein Eintrag | klein, mittel | rund (mit Fortschrittsring), rechteckig, Zeile | Eintrag. Ohne Auswahl der angeheftete bzw. nächste. |
| **Anstehend**: Liste | klein, mittel, groß | rechteckig | Liste, nur Aufgaben oder nur Ereignisse |
| **Überblick**: Zahlen | klein | rund, rechteckig, Zeile | – |

- **Home-Bildschirm:** Lange auf eine freie Stelle drücken → *Bearbeiten → Widget hinzufügen* → „Restzeit“.
- **Sperrbildschirm:** Sperrbildschirm gedrückt halten → *Anpassen → Sperrbildschirm* → auf den Widget-Bereich tippen.
- **Anpassen:** Widget lange drücken → *Widget bearbeiten*.
- **Abhaken im Widget:** Das Häkchen erscheint sofort. Den Verlauf, den nächsten Termin und neue Erinnerungen
  übernimmt die App beim nächsten Öffnen oder bei der nächsten Hintergrundaktualisierung.

---

## Datensicherung und Wiederherstellung

iOS löscht beim Entfernen einer App alle ihre Daten. Restzeit bietet deshalb mehrere Wege, die Daten außerhalb
der App aufzubewahren. Einstellbar unter *Einstellungen → Sicherung und iCloud*.

1. **iCloud-Synchronisierung** (mit Developer Program): Die Daten liegen in deiner privaten iCloud-Datenbank. Nach einer
   Neuinstallation mit derselben Apple-ID kommen sie von selbst zurück.
2. **Automatisch sichern:** Schalter an, fertig. Die Dateien landen in der App *Dateien* unter *Auf meinem iPhone →
   Restzeit*. Dieser Ordner verschwindet mit der App, deshalb besser *Eigenen Ordner wählen …* und einen Ordner in
   **iCloud Drive** nehmen. Gesichert wird nach jeder Änderung, täglich oder wöchentlich; die letzten 14 bleiben erhalten.
3. **Von Hand:** *Sicherung exportieren* speichert eine Datei mit allen Einträgen, Listen und dem Verlauf.
   *Als Tabelle exportieren (CSV)* erzeugt eine Datei für Numbers oder Excel.
4. **Wiederherstellen:** *Sicherung wiederherstellen* (auch direkt beim ersten Start nach einer Neuinstallation). Zur Wahl stehen
   - **Zusammenführen**: Fehlende Einträge werden ergänzt, vorhandene nur aktualisiert, wenn die Sicherung neuer ist.
   - **Ersetzen**: Alle aktuellen Daten werden durch die Sicherung ersetzt.
   Vorher zeigt die App, was sich ändert.

Vor dem ersten Start von Version 1.1 legt die App zusätzlich eine Kopie der alten Datenbank an.

> Ohne iCloud-Synchronisierung und ohne Sicherungsdatei außerhalb der App sind die Daten nach dem Löschen der App verloren.

---

## Veröffentlichen (Checkliste)

Die ausführliche Schritt-für-Schritt-Anleitung steht in [`docs/Launch-Anleitung.md`](docs/Launch-Anleitung.md),
fertige Texte für den App Store in [`docs/AppStore-Texte.md`](docs/AppStore-Texte.md). Kurzfassung:

1. **Apple Developer Program** beitreten.
2. **Eindeutige Kennung:** `RZ_BUNDLE_PREFIX` auf eine eigene Kennung setzen, am besten die eigene Domain rückwärts (`de.meinedomain`).
   Bundle-IDs lassen sich nach der Veröffentlichung nicht mehr ändern.
3. **iCloud** (optional, empfohlen): `RZ_ENABLE_CLOUDKIT = YES`. Vor der Veröffentlichung im Build aus Xcode
   *Einstellungen → Sicherung und iCloud → Entwicklung → iCloud-Schema anlegen* tippen. Das legt alle Datentypen und
   Felder in der Development-Umgebung an, auch Felder, die beim Testen leer geblieben sind. Danach im
   [CloudKit-Dashboard](https://icloud.developer.apple.com) das Schema mit *Deploy Schema Changes* nach **Production** übertragen.
   Ohne diesen Schritt synchronisiert die App-Store-Version nicht.
4. **App Store Connect:** App anlegen. Der Name „Restzeit“ ist dort eventuell schon vergeben, dann einen Zusatz wählen.
   Kategorie *Produktivität*.
5. **Datenschutz:**
   - Angabe zur Datenerfassung: **„Keine Daten erfasst“**. Das gilt, solange keine Analyse-, Werbe- oder Absturzdienste von Drittanbietern eingebaut werden.
   - **Datenschutzerklärung (URL)** ist Pflicht. Eine Vorlage liegt in [`docs/Datenschutz.md`](docs/Datenschutz.md).
     Sie lässt sich z. B. über GitHub Pages veröffentlichen.
   - Das Privacy Manifest (`PrivacyInfo.xcprivacy`) liegt für App, Widgets und Teilen-Funktion bereits bei.
6. **Export-Compliance:** `ITSAppUsesNonExemptEncryption = NO` ist in der `Info.plist` gesetzt.
7. **Version:** `MARKETING_VERSION` (z. B. 1.0) und `CURRENT_PROJECT_VERSION` (Build-Nummer) in `Config/Restzeit.xcconfig`.
   Die Build-Nummer muss bei jedem Upload steigen. Xcode erledigt das beim Hochladen normalerweise selbst.
8. **Screenshots** in den Größen, die App Store Connect verlangt, dazu Beschreibung, Schlüsselwörter, Support-URL und Altersfreigabe.
9. **Hochladen:** In Xcode *Product → Archive → Distribute App → App Store Connect*. Danach mit **TestFlight** testen.
10. **Spätere Änderungen am Datenmodell:** Nur Felder **hinzufügen**, immer mit Standardwert, nie umbenennen oder löschen.
    Dann stellt iOS die Datenbank selbst um, ein Migrationsplan ist nicht nötig. `StoreSafetyCopy.schemaVersion` in
    `App/Data/DataStack.swift` um 1 erhöhen, damit vorher eine Kopie entsteht, und Schritt 3 wiederholen (Schema anlegen
    und nach Production übertragen), bevor das Update erscheint. **Für 1.1 ist das nötig.**

---

## Tests

- **Kernlogik:** Im Terminal
  ```bash
  cd Packages/RestzeitCore && swift test
  ```
  oder in Xcode mit **⌘U** (Schema „Restzeit“). Die Tests laufen auch ohne iPhone und unter Linux.
- **Widgets ausprobieren:** Schema **„RestzeitWidgets“** wählen und starten. Fragt Xcode nach einer App, „Restzeit“ wählen.
- **Ganze App ohne Mac bauen:** auf GitHub unter *Actions → IPA bauen → Run workflow* den Zweig wählen. Auf `main` ersetzt
  das Ergebnis die Datei unter *Releases*, bei anderen Zweigen liegt sie nur beim jeweiligen Lauf.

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
│   ├── RestzeitApp.swift       Einstieg: Startbild sofort, Datenbank im Hintergrund
│   ├── Data/                   SwiftData-Modell (CloudKit-tauglich), Datenbank, Aktionen (Erledigen, Verschieben …)
│   ├── Services/               Abgleich, Import, Mitteilungen, Sicherung, Diktat, PDF, App-Symbol, Einstellungen
│   ├── Intents/                Siri und Kurzbefehle
│   ├── Views/                  Übersicht, Kalender, Statistik, Detail, Editor, Import, Einstellungen, Einführung, Spielmodus
│   ├── Entitlements/           Berechtigungen (App Group, iCloud), je nach Schalter in der xcconfig
│   ├── Assets.xcassets         App-Symbole (hell, dunkel, getönt) und Akzentfarbe
│   ├── *.xcstrings             Texte, die iOS selbst anzeigt (Berechtigungen, Kurzbefehle), deutsch und englisch
│   ├── Info.plist
│   └── PrivacyInfo.xcprivacy
├── Widgets/                    Widget-Erweiterung (Ablaufende Zeit, Countdown, Anstehend, Überblick)
├── Share/                      Teilen an Restzeit: liest Text, Webseiten, Bilder, PDF- und Kalenderdateien
├── Shared/                     Gemeinsam genutzt (App Group, Farbthemen, Formatierung, Mitteilungen, App Intents)
├── Packages/RestzeitCore/      Plattformunabhängige Kernlogik mit Unit-Tests
│   ├── Sources/RestzeitCore/   Termine und Wiederholungen, Texterkennung, Abgleichplanung, Texte (de/en), Kalenderdateien,
│   │                           Sicherung, Statistik, Punkte, Widget-Daten, Symbolvorschläge
│   └── Tests/                  111 Tests
├── Config/Restzeit.xcconfig    Eigene Einstellungen (Kennung, Team, App Group, iCloud, Version)
├── .github/workflows/ipa.yml   GitHub baut bei jedem Code-Push eine IPA-Datei (für SideStore)
├── docs/
│   ├── Kostenlos-aufs-iPhone.md  Ohne Developer Program und ohne Mac aufs eigene iPhone
│   ├── Launch-Anleitung.md     Veröffentlichen Schritt für Schritt
│   ├── AppStore-Texte.md       Texte für App Store Connect zum Kopieren (deutsch und englisch)
│   └── Datenschutz.md          Vorlage für die Datenschutzerklärung
├── project.yml                 XcodeGen-Beschreibung des Projekts
└── Restzeit.xcodeproj          Fertiges Xcode-Projekt
```

**Begriffe im Code:**
- *Aufgabe* (`task`) und *Ereignis* (`event`) sind die beiden Arten von Einträgen.
- *Wiederholung*: `once` (einmalig), `fixed` (fester Rhythmus), `afterCompletion` (ab Erledigung).
- *Liste* heißt im Code `ItemCategory`, *Bereich* (Privat, Arbeit) `Workspace`.
- App-interne Links: `restzeit://item/‹ID›` öffnet einen Eintrag (Widgets, Mitteilungen), `restzeit://new` das Schreibfeld.
- Alle Texte der Oberfläche stehen direkt an der Stelle, an der sie gebraucht werden: `L("Deutsch", "English")`.
- Farben kommen immer aus `@Environment(\.theme)`. Das Farbthema beim ersten Start steht in `ThemeID.standard`
  (`Shared/Theme.swift`); dazu passen `AppIcon`, `AccentColor` und `LaunchBackground` in den Assets.

## Bekannte Grenzen

- Nur iPhone, Hochformat. Kein eigenes iPad- oder Mac-Layout.
- iOS lässt Apps im Hintergrund nur gelegentlich laufen. Ein neuer Kalendertermin erscheint deshalb spätestens beim
  nächsten Öffnen, nicht immer sofort im Widget.
- Im Widget abgehakte Aufgaben verarbeitet die App vollständig erst beim nächsten Öffnen oder bei der nächsten
  Hintergrundaktualisierung.
- Einsprechen in der App braucht ein iPhone und eine Sprache, die iOS ohne Internet erkennt. Sonst hilft Siri.
