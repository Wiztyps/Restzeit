# Taskpilot

Taskpilot ist eine iPhone-App, die zeigt, wie viel Zeit bis zu einem Termin bleibt - für Aufgaben, Fristen und
Ereignisse, einmalig, wiederkehrend oder ganz ohne Termin. Was nicht rechtzeitig erledigt wird, bleibt offen, bis du
es abhakst. Einmal verbunden, hält die App Kalender und Erinnerungen von selbst auf demselben Stand.

**Zum Namen:** Bis Version 1.0 hieß die App „Restzeit“, ab 1.1 heißt sie „Taskpilot“. Das Projekt, seine Dateien und alle
Kennungen heißen weiter „Restzeit“ bzw. `kayu.restzeit`, sonst wäre es für Apple eine neue App. Wo der Name steht, sagt der
Abschnitt [Den Namen ändern](#den-namen-ändern).

**Stand:** Version 1.0 ist seit dem 21. Dezember 2026 [im App Store](https://apps.apple.com/de/app/restzeit-t/id6848832170)
(dort als „Restzeit T-“). Version 1.1 liegt im Zweig `version-1.1` und seit dem 23. Dezember 2026 bei Apple zur Prüfung. Ihre Kernlogik
(Termine, Wiederholungen, Texterkennung, Abgleich, Sicherung, Statistik) ist mit 146 Unit-Tests abgesichert. App,
Widgets und Teilen-Funktion baut GitHub zur Probe (siehe [Tests](#tests)).

---

## Funktionen

**Countdown**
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
- **Schnell verschieben:** Lange auf eine Aufgabe drücken → *Verschieben* → Heute, Morgen, Wochenende, Nächste Woche oder
  ein eigenes Datum. Sind mindestens zwei Aufgaben überfällig, verschiebt *Alles auf heute* neben der Überschrift alle auf
  einmal. Beides lässt sich rückgängig machen.
- Felder für Ort, Link, Person oder Telefon, Dauer, Priorität, Unterliste und Notizen.

**Schnell eintragen**
- Ein Satz genügt: „Zahnarzt am 5. Januar 10 Uhr in der Kantstraße“ wird zu Titel, Datum, Uhrzeit und Ort (Deutsch und
  Englisch).
- Nach dem Hinzufügen schließt sich das Schreibfeld. Wer mehrere Einträge hintereinander tippt oder einspricht, lässt es
  unter *Einstellungen → Darstellung* offen. Dort lässt es sich auch gleich beim Öffnen der App zeigen.
- **Einsprechen** über das Mikrofon, die Erkennung läuft auf dem iPhone. Ohne App geht es über Siri: „Neuer Eintrag in
  Taskpilot“.
- **Tasten** für Kontrollzentrum, Sperrbildschirm und Aktionstaste: *Neuer Eintrag* öffnet das Schreibfeld, *Einsprechen*
  gleich das Mikrofon.
- **Teilen an Taskpilot** aus anderen Apps: Text, Webseiten, Links, Bilder, PDF- und Kalenderdateien, Kontakte und Orte.
  Datum, Ort und Notiz füllt die App vor.
- Frisch Angelegtes steht zuerst oben und reiht sich beim Wechsel der Ansicht ein.

**Überblick und Auswertung**
- Übersicht in zwei Ansichten: *Alles* (Aufgaben und Ereignisse nach Dringlichkeit: Überfällig, Heute, Ohne Termin, Morgen
  und so weiter) und *Listen* (die eigenen Listen wie in der App Erinnerungen, auf Wunsch alle zusammen auf einer Seite).
  Oben steht unter *Alles*, was überfällig, heute und in 7 Tagen dran ist, unter *Listen* stehen die Kacheln Heute,
  Überfällig, Ohne Termin und Alle Listen. Ein Tipp auf eine Zahl oder Kachel zeigt die Einträge dahinter. Beides ist
  gleich hoch, beim Wechsel springt nichts.
  Womit die App beginnt, steht unter *Einstellungen → Darstellung → Startansicht*.
- **Listen** auf einer Seite (Filter-Symbol oben oder *Einstellungen → Listen*): Der Schalter blendet eine Liste oder einen
  Kalender aus, ein Tipp auf den Namen bearbeitet sie, Ziehen ändert die Reihenfolge. Ausgeblendetes fehlt in Übersicht,
  Kalender und Widgets und zählt am App-Symbol nicht mit, nur die Suche findet es weiterhin. Mit *Ereignisse in der
  Übersicht* aus zeigt die Übersicht nur Aufgaben, Ereignisse stehen dann nur im Kalender.
- Lange Abschnitte („Nächste 30 Tage“, „Später“) zeigen erst fünf Einträge und klappen auf Wunsch auf.
- Aufgaben ohne Termin stehen gleich nach „Heute“, Wichtiges und Neues zuerst. Ab sechs sind vier zu sehen, der Rest
  klappt auf Wunsch auf. So gehen sie auch unter vielen Kalenderterminen nicht verloren.
- **Kalender** mit eigenen Terminen und denen aus den verbundenen iOS-Kalendern. *Monat*: das Raster, darunter ab dem
  gewählten Tag alle weiteren Tage mit Überschrift, samt Aufgaben und Erledigtem. *Liste*: nur Termine, alle kommenden
  untereinander. Beide reichen so weit wie der Zeitraum unter *Einstellungen → Kalender und Erinnerungen*.
- **iPhone-Suche:** Offene Einträge erscheinen in der Suche auf dem Home-Bildschirm. Ein Tipp öffnet den Eintrag.
- Statistik für Woche, Monat und Jahr: Pünktlichkeit, Erledigtes im Verlauf, was in den nächsten Wochen ansteht.
- Liste als **PDF** (Menü „Mehr“ in Übersicht und Listen).

**Kalender und Erinnerungen** (Details unten)
- Ein Tipp auf „Verbinden“, danach läuft der Abgleich in beide Richtungen von selbst. Deine Einträge stehen auch im Apple
  Kalender, neue Termine von dort erscheinen hier, und abgehakt ist in beiden Apps abgehakt.
- Einmaliger Import aus allen Kalendern in iOS (iCloud, Google, Outlook/Exchange, Yahoo, CalDAV), aus .ics-Dateien und Abo-Adressen.

**Aussehen**
- Vier Farbthemen (Marine, Tanne, Pflaume, Graphit), hell und dunkel. App-Symbol zur Wahl: Treppe, Uhr oder Schlange.
- Privat und Arbeit lassen sich trennen (*Einstellungen → Listen*) und oben in der Übersicht umschalten. „Arbeit“ hat eigene
  Farben, der Aufbau ist derselbe.
  - Ein **iOS-Fokus** kann umschalten: *iPhone-Einstellungen → Fokus → einen Fokus wählen → Filter hinzufügen → Taskpilot*.
    Geht der Fokus aus, steht wieder der vorige Bereich da.
  - Mit *Nur Arbeitstage zählen* steht in Arbeit „8 Arbeitstage“ statt „12 Tage“. Wochenenden und die Feiertage des
    gewählten Bundeslands (oder Österreichs) fallen weg. Überfälliges und Einträge aus Listen für beide Bereiche zählen
    weiter in Tagen.
- Deutsch und Englisch, umschaltbar in den Einstellungen.
- Einführung auf vier Seiten vor dem ersten Start, später unter *Einstellungen → Hilfe und Info → Einführung ansehen*.
- Nach dem Update auf 1.1 zeigt eine Seite einmal, was neu ist, vor allem den neuen Namen. Später steht sie unter
  *Einstellungen → Hilfe und Info → Neu in 1.1*. Für künftige Updates stehen Version und Punkte in
  `App/Views/Onboarding/NewsView.swift`.
- „Hannahconda Beta“: Spielmodus in Pink oder Marine, mit Punkten und eigenen Belohnungen (*Einstellungen → Hilfe und Info*, dort
  steht ein kleiner Tipp). Der Name erscheint nur beim Freischalten und am Schalter in den Einstellungen.

**Widgets** für Home-Bildschirm und Sperrbildschirm, Aufgaben lassen sich direkt im Widget abhaken.

**Mitteilungen** mit Vorlaufzeiten pro Eintrag, täglicher Erinnerung bei Überfälligkeit, optionaler Tagesübersicht,
Zahl am App-Symbol und den Aktionen „Erledigt“ und „Morgen erinnern“.

**Countdown auf dem Sperrbildschirm** (und in der Dynamic Island) in den letzten Stunden vor einem Termin. Details unter
[Widgets](#widgets).

**Siri und Kurzbefehle**: „Neuer Eintrag in Taskpilot“, „Was steht an in Taskpilot“, „Erledige *Eintrag* in Taskpilot“,
„Öffne *Eintrag* in Taskpilot“.

**Datensicherung**: iCloud-Synchronisierung, automatische Sicherung (Ordner auf dem iPhone oder z. B. in iCloud Drive),
Export und Wiederherstellung als Datei, CSV-Export. Gelöschte Einträge lassen sich 30 Tage lang zurückholen. Details unten.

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
| Widgets mit Daten und Teilen-Funktion (App Group) | nicht sicher. Scheitert das Signieren, `RZ_ENABLE_APP_GROUP = NO` (Widgets zeigen dann nur einen Hinweis, Teilen geht nicht) | ja |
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

Beim ersten Start verbindest du auf Wunsch Kalender und Erinnerungen, schaltest Mitteilungen ein und legst leer, mit
Beispielen oder aus einer Sicherung los. Beispiele lassen sich später in den Einstellungen wieder entfernen.

### Schalter in `Config/Restzeit.xcconfig`

| Einstellung | Standard | Bedeutung |
|---|---|---|
| `RZ_APP_NAME` | `Taskpilot` | Name unter dem App-Symbol (siehe [Den Namen ändern](#den-namen-ändern)). |
| `RZ_BUNDLE_PREFIX` | `kayu` | Präfix aller Kennungen. Daraus entstehen App `kayu.restzeit`, Widgets `kayu.restzeit.widgets`, Teilen-Funktion `kayu.restzeit.share`, App Group `group.kayu.restzeit` und iCloud-Container `iCloud.kayu.restzeit`. Seit dem ersten Upload fest. |
| `DEVELOPMENT_TEAM` | eingetragen | Team-ID. |
| `RZ_ENABLE_APP_GROUP` | `YES` | Gemeinsamer Speicher für App, Widgets und Teilen-Funktion. Scheitert das Signieren daran (kann bei kostenlosen Accounts passieren), auf `NO` stellen. Die App läuft dann normal, Widgets zeigen aber nur einen Hinweis, und das Teilen an die App geht nicht. |
| `RZ_ENABLE_CLOUDKIT` | `YES` | iCloud-Synchronisierung über CloudKit. Nur mit Developer Program. |
| `MARKETING_VERSION` | `1.1` | Versionsnummer im App Store. Für jedes Update erhöhen. Nur hier ändern, nicht im Reiter *General*, sonst unterscheiden sich die Targets. |
| `CURRENT_PROJECT_VERSION` | `2` | Build-Nummer. Xcode zählt sie beim Hochladen normalerweise selbst hoch. |

**iCloud:** Meldet Xcode, dass App Group oder Container fehlen: auf
[developer.apple.com/account](https://developer.apple.com/account) unter *Certificates, IDs & Profiles → Identifiers → „+“*
die App Group und den iCloud-Container anlegen, dann in Xcode *Try Again*
(Details in [`docs/Launch-Anleitung.md`](docs/Launch-Anleitung.md), Phase 4).
Lässt sich die iCloud-Datenbank beim Start nicht einrichten, arbeitet die App mit der lokalen Datenbank weiter.
Den Stand zeigt *Einstellungen → Daten und Sicherung*.

### Den Namen ändern

Der Name steht an zwei Stellen, die zusammenpassen müssen:

1. `RZ_APP_NAME` in `Config/Restzeit.xcconfig` (Home-Bildschirm, iOS-Einstellungen, Siri). Wie Siri den Namen noch verstehen
   soll, steht als `INAlternativeAppNames` in `App/Info.plist` („Task Pilot“).
2. `AppName.current` in `Packages/RestzeitCore/Sources/RestzeitCore/AppName.swift` (alle Texte in der App). Den bisherigen
   Namen dort in `AppName.all` stehen lassen, dann findet die App ihren Kalender und ihre Sicherungen wieder.

Dazu kommen der Name in App Store Connect, die Texte in [`docs/AppStore-Texte.md`](docs/AppStore-Texte.md) und die Webseiten.
Bundle-IDs, App Group und iCloud-Container **nie** umbenennen: Damit verlöre jeder seine Daten.

---

## Kalender und Erinnerungen

Taskpilot arbeitet mit den Kalendern und Listen, die in iOS eingerichtet sind. Zugangsdaten bekommt die App dabei nie zu
sehen. **Google, Outlook, Exchange, Yahoo und andere** fügst du auf dem iPhone hinzu: *Einstellungen → Apps → Kalender →
Kalenderaccounts → Account hinzufügen*. Danach erscheinen sie in Taskpilot.

### Automatisch verbinden

Ein Tipp auf **Verbinden** und die Erlaubnis von iOS genügen. Die App bietet das beim ersten Start an, nach dem Update auf
1.1 einmal von selbst und jederzeit unter *Einstellungen → Kalender und Erinnerungen*. Danach läuft alles von allein:

| | Wirkung |
|---|---|
| Deine **Aufgaben** | stehen auch in Erinnerungen, in der Liste „Taskpilot“ |
| Deine **Ereignisse** | stehen auch im Kalender „Taskpilot“ |
| **Erinnerungslisten** und **Kalender** aus iOS | werden zu Listen in Taskpilot, auch neue. Anlegen, Ändern, Abhaken und Löschen wirken in beide Richtungen. |
| **Feiertage, Geburtstage, Abos** | erscheinen nur im Kalender der App, denn dort lässt sich nichts ändern. |

- **Alles im Apple Kalender:** Ab iOS 18 zeigt er auch Erinnerungen mit Termin. Fehlen sie, dort unter *Kalender* den Eintrag
  *Geplante Erinnerungen* einschalten.
- **Aktualisiert** wird beim Öffnen, bei jeder Änderung, alle fünf Minuten, solange die App offen ist, durch Herunterziehen
  und von Zeit zu Zeit im Hintergrund. Den Zeitpunkt im Hintergrund bestimmt iOS.
- **Nichts doppelt:** Steht derselbe Termin schon in beiden Apps, werden die Einträge verbunden.
- **Abhaken:** Kalender kennen kein „erledigt“, deshalb bekommen abgehakte Termine dort ein „✓“ vor den
  Titel. Bei Terminen mit Teilnehmern bleibt das Häkchen in Taskpilot, sonst bekämen alle eine Änderung zugeschickt.
- **Löschen:** Eigene Einträge verschwinden zusammen mit ihrer Kopie unter „Taskpilot“. Kommt ein Eintrag aus einem anderen
  Kalender, fragt die App, ob er auch dort weg soll. Fehlen auf einmal sehr viele Termine (z. B. weil ein Account abgemeldet
  wurde), fragt sie ebenfalls nach.
- **Feinauswahl** unter *Einzelne Kalender trennen*: Jeder Kalender ist *Verbunden*, steht *Nur im Kalender* oder ist
  *Getrennt*, jede Erinnerungsliste an oder aus. In Kalender und Erinnerungen bleibt dabei alles, wie es ist. Wer etwas nur
  nicht sehen will, blendet es besser unter *Listen* aus.
- Übernommen werden Termine der nächsten 6 Monate (einstellbar von 30 Tagen bis 1 Jahr).
- Bei Einträgen aus Kalender und Erinnerungen melden sich diese Apps selbst, so wie es dort eingestellt ist. An deine eigenen
  erinnert Taskpilot. Wer von Taskpilot an alles erinnert werden möchte, schaltet das unter *Einstellungen → Mitteilungen* ein.
- Serien mit ungewöhnlichem Rhythmus (z. B. „jeden 2. Dienstag“) zeigt Taskpilot an, ihre Regel ändert es nicht.

### Einmalig importieren

*Einstellungen → Daten und Sicherung → Importieren*: Termine aus Kalendern, Erinnerungen, Kalenderdateien (.ics) oder
Abo-Adressen auswählen und als Kopie übernehmen. Ist die App verbunden, bleiben hier nur Datei und Abo-Adresse, denn alles
andere kommt von selbst. Eine .ics-Datei öffnest du auch direkt aus Mail oder Dateien mit *Teilen → Taskpilot*.

**Abo-Adresse von Google:** Im Browser unter *Google Kalender → Einstellungen → Kalender auswählen → Kalender integrieren*
die „Privatadresse im iCal-Format“ kopieren und in Taskpilot einfügen. Sie bleibt nur auf dem Gerät gespeichert.

Umgekehrt trägt *Mehr (…) → In Kalender eintragen* auf der Detailseite einen einzelnen Eintrag in den iOS-Kalender ein.

---

## Widgets

| Widget | Home-Bildschirm | Sperrbildschirm | Einstellbar |
|---|---|---|---|
| **Ablaufende Zeit**: ein Strich je Tag auf einer Skala, groß als Kalenderblatt, dazu die laufende Uhr. Am letzten Tag zählen die Striche Stunden. | klein, mittel, groß | rund, rechteckig, Zeile über der Uhr | Eintrag. Ohne Auswahl der angeheftete bzw. nächste. |
| **Countdown**: ein Eintrag mit den Tagen bis dahin | klein, mittel | rund (mit Fortschrittsring), rechteckig, Zeile | Eintrag. Ohne Auswahl der angeheftete bzw. nächste. |
| **Anstehend**: Liste mit Datum, Uhrzeit, Titel und verbleibender Zeit | klein, mittel, groß | rechteckig | Liste, nur Aufgaben oder nur Ereignisse |
| **Überblick**: überfällig, heute, sieben Tage | klein | rund, rechteckig, Zeile | - |

- **Home-Bildschirm:** Lange auf eine freie Stelle drücken → *Bearbeiten → Widget hinzufügen* → „Taskpilot“.
- **Sperrbildschirm:** Sperrbildschirm gedrückt halten → *Anpassen → Sperrbildschirm* → auf den Widget-Bereich tippen.
- **Anpassen:** Widget lange drücken → *Widget bearbeiten*.
- **Abhaken im Widget:** Das Häkchen erscheint sofort. Den Verlauf, den nächsten Termin und neue Erinnerungen
  übernimmt die App beim nächsten Öffnen oder bei der nächsten Hintergrundaktualisierung.
- **Tasten im Kontrollzentrum:** Kontrollzentrum öffnen → oben links **„+“** → *Steuerelement hinzufügen* → „Taskpilot“. Auf
  dem Sperrbildschirm ersetzen sie unten die Taschenlampe oder die Kamera (*Anpassen → Sperrbildschirm*).

**Countdown auf dem Sperrbildschirm.** Für den nächsten Termin mit Uhrzeit, immer nur einer. Ab iOS 26 beginnt er von selbst
zwei Stunden vorher. Davor startet er, wenn die App in den letzten vier Stunden vor dem Termin geöffnet wird. Beim ersten
Mal fragt iOS, ob Taskpilot das darf. Wer ihn wegwischt, sieht ihn für diesen Termin nicht noch einmal. Unter
*Einstellungen → Mitteilungen → Countdown* gilt er für Termine mit Mitteilung (Vorgabe), für alle Termine, auch die aus
verbundenen Kalendern, oder gar nicht.

---

## Datensicherung und Wiederherstellung

iOS löscht beim Entfernen einer App alle ihre Daten. Taskpilot bietet deshalb mehrere Wege, die Daten außerhalb
der App aufzubewahren. Einstellbar unter *Einstellungen → Daten und Sicherung*.

1. **iCloud-Synchronisierung** (mit Developer Program): Die Daten liegen in deiner privaten iCloud-Datenbank. Nach einer
   Neuinstallation mit derselben Apple-ID kommen sie von selbst zurück.
2. **Automatisch sichern:** Schalter an, fertig. Die Dateien landen in der App *Dateien* unter *Auf meinem iPhone →
   Taskpilot*. Dieser Ordner verschwindet mit der App, deshalb besser *Eigenen Ordner wählen …* und einen Ordner in
   **iCloud Drive** nehmen. Gesichert wird nach jeder Änderung, täglich oder wöchentlich; die letzten 14 bleiben erhalten.
3. **Von Hand:** *Sicherung exportieren* speichert eine Datei mit allen Einträgen, Listen und dem Verlauf.
   *Als Tabelle exportieren (CSV)* erzeugt eine Datei für Numbers oder Excel.
4. **Wiederherstellen:** *Sicherung wiederherstellen* (auch direkt beim ersten Start nach einer Neuinstallation). Zur Wahl stehen
   - **Zusammenführen**: Fehlende Einträge werden ergänzt, vorhandene nur aktualisiert, wenn die Sicherung neuer ist.
   - **Ersetzen**: Alle aktuellen Daten werden durch die Sicherung ersetzt.
   Vorher zeigt die App, was sich ändert.

**Zuletzt gelöscht:** Gelöschte Einträge bleiben samt Verlauf 30 Tage lang unter *Daten und Sicherung → Zuletzt gelöscht*,
auch wenn sie in Kalender oder Erinnerungen gelöscht wurden. *Zurückholen* stellt sie wieder her, bei verbundenen Einträgen
auch dort. Vergangene Termine, die nur verschwinden, weil sie vorbei sind, stehen nicht darunter.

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
   *Einstellungen → Daten und Sicherung → Entwicklung → iCloud-Schema anlegen* tippen. Das legt alle Datentypen und
   Felder in der Development-Umgebung an, auch Felder, die beim Testen leer geblieben sind. Danach im
   [CloudKit-Dashboard](https://icloud.developer.apple.com) das Schema mit *Deploy Schema Changes* nach **Production** übertragen.
   Ohne diesen Schritt synchronisiert die App-Store-Version nicht.
4. **App Store Connect:** App anlegen. „Taskpilot“ allein ist dort vergeben, deshalb steht der Name mit Zusatz.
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
│   ├── Services/               Abgleich, Import, Mitteilungen, Sperrbildschirm-Countdown, iPhone-Suche, Sicherung, Diktat,
│   │                           PDF, App-Symbol, Einstellungen
│   ├── Intents/                Siri, Kurzbefehle und Fokusfilter
│   ├── Views/                  Übersicht, Kalender, Statistik, Detail, Editor, Import, Einstellungen, Einführung, Spielmodus
│   ├── Entitlements/           Berechtigungen (App Group, iCloud), je nach Schalter in der xcconfig
│   ├── Assets.xcassets         App-Symbole (hell, dunkel, getönt) und Akzentfarbe
│   ├── Resources/              Texte, die iOS selbst anzeigt (Kurzbefehle, Fokusfilter, Tasten), deutsch und englisch;
│   │                           stummer Ton für den Countdown
│   ├── InfoPlist.xcstrings     Texte der Berechtigungen, AppShortcuts.xcstrings die Sätze für Siri
│   ├── Info.plist
│   └── PrivacyInfo.xcprivacy
├── Widgets/                    Widgets (Ablaufende Zeit, Countdown, Anstehend, Überblick), Sperrbildschirm-Countdown, Tasten
├── Share/                      Teilen-Funktion: liest Text, Webseiten, Bilder, PDF- und Kalenderdateien
├── Shared/                     Gemeinsam genutzt (App Group, Farbthemen, Zeitskala, Formatierung, Mitteilungen, App Intents)
├── Packages/RestzeitCore/      Plattformunabhängige Kernlogik mit Unit-Tests
│   ├── Sources/RestzeitCore/   Termine und Wiederholungen, Texterkennung, Abgleichplanung, Texte (de/en), Kalenderdateien,
│   │                           Sicherung, Statistik, Punkte, Widget-Daten, Symbolvorschläge, Arbeitstage und Feiertage
│   └── Tests/                  146 Tests
├── Config/Restzeit.xcconfig    Eigene Einstellungen (Kennung, Team, App Group, iCloud, Version)
├── .github/workflows/ipa.yml   GitHub baut bei jedem Code-Push eine IPA-Datei (für SideStore)
├── docs/
│   ├── Kostenlos-aufs-iPhone.md  Ohne Developer Program und ohne Mac aufs eigene iPhone
│   ├── Launch-Anleitung.md     Veröffentlichen Schritt für Schritt
│   ├── Nach-der-Freigabe.md    Was nach der Genehmigung von 1.1 zu tun ist: Store-Seite, Webseiten, GitHub
│   ├── AppStore-Texte.md       Texte für App Store Connect zum Kopieren (deutsch und englisch)
│   ├── Store-Bilder/           1.1: wie in App Store Connect. Neue-Seite: Gestaltung für die Zeit nach der Freigabe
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
- `App/Localizable.xcstrings` und `Widgets/Localizable.xcstrings` sind abgelöst und gehören zu keinem Target mehr, die Texte
  stehen unter `Resources`. Xcode ergänzte die alten Dateien bei jedem Bauen. Sie bleiben unverändert liegen, damit *Pull*
  nicht an diesen lokalen Änderungen scheitert. `SWIFT_EMIT_LOC_STRINGS = NO` verhindert, dass das wieder passiert.

## Bekannte Grenzen

- Nur iPhone, Hochformat. Kein eigenes iPad- oder Mac-Layout.
- iOS lässt Apps im Hintergrund nur gelegentlich laufen. Ein neuer Kalendertermin erscheint deshalb spätestens beim
  nächsten Öffnen, nicht immer sofort im Widget. Umgekehrt steht ein neuer Eintrag sofort im Apple Kalender.
- Im Widget abgehakte Aufgaben verarbeitet die App vollständig erst beim nächsten Öffnen oder bei der nächsten
  Hintergrundaktualisierung.
- Einsprechen in der App braucht ein iPhone und eine Sprache, die iOS ohne Internet erkennt. Sonst hilft Siri.
- Den Countdown auf dem Sperrbildschirm kann nur die geöffnete App starten oder planen. Ein Termin, der erst danach über
  Kalender oder ein anderes Gerät dazukommt, bekommt ihn beim nächsten Öffnen. Kommt die App bis zum Termin nicht mehr zum
  Zug, bleibt der Countdown danach mit „Jetzt“ stehen, bis die App läuft oder jemand ihn wegwischt, höchstens zwölf Stunden
  nach seinem Beginn.
