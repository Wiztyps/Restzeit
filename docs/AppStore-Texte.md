# Texte für App Store Connect

Vorschläge zum Kopieren. Anpassen ist ausdrücklich erlaubt. Die Zeichenzahl steht jeweils dabei.
Die Schritte, wo die Texte hingehören, stehen in [`Launch-Anleitung.md`](Launch-Anleitung.md).

---

## Name (max. 30 Zeichen)

```
Restzeit
```

Ist der Name im App Store schon vergeben, eine dieser Varianten nehmen. Auf dem Home-Bildschirm heißt die App trotzdem „Restzeit“.

```
Restzeit – Countdown & Fristen
```

```
Restzeit: Tage bis zum Termin
```

## Untertitel (max. 30 Zeichen)

```
Countdowns, Fristen & Aufgaben
```

Alternative:

```
Tage zählen, nichts vergessen
```

## Werbetext (max. 170 Zeichen)

Kann jederzeit ohne neue Prüfung geändert werden.

```
Wie viele Tage noch? Restzeit zählt für dich herunter – für Termine, Fristen und wiederkehrende Aufgaben. Mit Widgets für Home- und Sperrbildschirm.
```

## Beschreibung (max. 4000 Zeichen)

```
Restzeit zeigt dir auf einen Blick, wie viel Zeit bis zu deinen Terminen, Fristen und Aufgaben bleibt – als Countdown in Tagen.

EINMALIG ODER WIEDERKEHREND
• Einmalige Ereignisse wie Urlaub, Prüfung oder Konzert
• Feste Rhythmen wie Geburtstage, Miete oder Jahrestage
• Aufgaben, die ab Erledigung neu starten: „Wasserfilter alle 6 Wochen“ oder „Ölwechsel 12 Monate nach dem letzten“

NICHTS GEHT VERLOREN
Was du nicht rechtzeitig schaffst, bleibt als überfällig stehen, bis du es erledigst. Erst dann beginnt die nächste Runde – gerechnet ab dem Tag, an dem du es wirklich erledigt hast. Den Abstand legst du in Tagen, Wochen, Monaten oder Jahren fest.

ALLES IM BLICK
• Übersicht: Überfällig, Heute, Morgen, nächste 7 und 30 Tage
• Kalenderansicht für jeden Monat
• Statistik: offene und überfällige Aufgaben, Pünktlichkeit, durchschnittliche Verspätung, Erledigungen pro Monat und Verteilung nach Kategorien

AUS DEM KALENDER ÜBERNEHMEN
Übernimm Termine und Erinnerungen aus deinem iPhone-Kalender – auch aus Google, Outlook oder anderen Konten, die du in iOS eingebunden hast. Kalenderdateien (.ics) und Kalender-Abos lassen sich ebenfalls importieren.

WIDGETS
Countdown, Anstehend und Überblick für Home-Bildschirm und Sperrbildschirm. Aufgaben hakst du direkt im Widget ab.

ERINNERUNGEN
Mitteilungen vor dem Termin – mit „Erledigt“ und „Morgen erinnern“ direkt in der Mitteilung.

SIRI UND KURZBEFEHLE
Frag „Was steht an?“ oder erledige Aufgaben per Kurzbefehl.

DEINE DATEN GEHÖREN DIR
• Kein Konto, keine Werbung, kein Tracking
• Synchronisierung über deine private iCloud
• Automatische Sicherung in einen Ordner deiner Wahl, z. B. in iCloud Drive – sie bleibt erhalten, auch wenn du die App löschst
• Export als JSON oder CSV
```

## Schlüsselwörter (max. 100 Zeichen)

Mit Komma trennen, ohne Leerzeichen. Wörter aus Name und Untertitel nicht wiederholen, die zählen schon.

```
termin,erinnerung,tage,wiederkehrend,widget,deadline,wartung,zähler,kalender,geburtstag,ablauf
```

## Kategorie

- Primär: **Produktivität**
- Sekundär (optional): **Dienstprogramme**

## Altersfreigabe

Im Fragebogen jede Frage mit „Nein“ bzw. „Keine“ beantworten. Die App enthält keine solchen Inhalte und hat
keinen Browser, keinen Chat, keine nutzergenerierten Inhalte und keine Werbung. Ergebnis: **4+**.

## Adressen (Support und Datenschutz)

Die Seiten liegen im Zweig `gh-pages` dieses Repositorys und kommen über GitHub Pages
(Einrichtung: [`Launch-Anleitung.md`](Launch-Anleitung.md), Phase 7). Dieselben Adressen stehen in der App
unter *Einstellungen → Über Restzeit*.

- **Support URL:** `https://wiztyps.github.io/Restzeit/support.html`
- **Privacy Policy URL:** `https://wiztyps.github.io/Restzeit/datenschutz.html`
- **Marketing URL:** leer lassen

## Copyright

```
2026 Vorname Nachname
```

## Hinweise für die App-Prüfung („Notes“ unter App Review Information)

Englisch ist für das Prüfteam am sichersten. „Sign-in required“ **nicht** anhaken.

```
No account or login is required.

On first launch, tap "Mit Beispielen starten" (Start with examples) to load sample entries.

Calendar import is optional: on the "Übersicht" tab, long-press the "+" button and choose "Aus Kalender übernehmen", or go to "Einstellungen" > "Aus Kalender importieren". Calendars and reminders are read only on the device. The app works fully without calendar access.

Sync uses the user's private iCloud (CloudKit) database. There is no server and no data collection.

Widgets are available for the Home Screen and the Lock Screen.

The app's user interface is in German.
```

## Neuerungen (bei Updates, „What's New in This Version“)

```
• Neu: …
• Verbessert: …
• Fehler behoben: …
```

## Screenshot-Reihenfolge (Vorschlag)

Mit Beispieldaten im Simulator aufnehmen (Anleitung, Phase 9).

1. Übersicht mit Überfällig, Heute und Nächste 7 Tage
2. Detail einer Aufgabe, die ab Erledigung neu startet (mit Verlauf)
3. Statistik
4. Kalender
5. Home-Bildschirm mit Widgets
6. Editor mit Wiederholung „ab Erledigung“
