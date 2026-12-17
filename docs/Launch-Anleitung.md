# Restzeit veröffentlichen – Schritt für Schritt

Diese Anleitung führt vom Code bis zur fertigen App im App Store, auch ohne Vorerfahrung.
Fertige Texte zum Kopieren stehen in [`AppStore-Texte.md`](AppStore-Texte.md).

> **Wichtig:** Die App wurde noch nie in Xcode gebaut, weil beim Erstellen kein Mac zur Verfügung stand.
> Rechne beim ersten Bauen mit Fehlermeldungen. Kopiere sie in den Chat mit Claude, dann wird der Code korrigiert.

Xcode gibt es nur auf Englisch, deshalb stehen Menüs und Schaltflächen hier englisch. App Store Connect zeigt
je nach Spracheinstellung deutsche oder englische Bezeichnungen.

## Überblick

| | |
|---|---|
| **Kosten** | Apple Developer Program: 99 US-Dollar pro Jahr (der Betrag in Euro wird bei der Anmeldung angezeigt). Die App selbst bietest du kostenlos an. |
| **Du brauchst** | einen Mac, auf dem eine aktuelle Xcode-Version läuft · dein iPhone mit iOS 18 oder neuer und ein Kabel · einen Apple Account mit Zwei-Faktor-Authentifizierung · eine Kreditkarte |
| **Zeit** | Anmeldung bei Apple: oft 1–2 Tage, manchmal Wochen. Einrichten und Testen: 1–2 Abende. Prüfung durch Apple: meist unter 24 Stunden, rund um Weihnachten (22.–27. Dezember) länger. |

**Ablauf:** 1 Code sichern → 2 Developer Program → 3 Mac einrichten → 4 Projekt einstellen → 5 auf dem iPhone testen →
6 iCloud freischalten → 7 Webseiten → 8 App in App Store Connect anlegen → 9 App-Seite ausfüllen → 10 hochladen →
11 TestFlight → 12 einreichen → 13 veröffentlichen

---

## 1. Code sichern (empfohlen)

Damit Claude die App später ändern kann, muss der Code an einem festen Ort liegen.

- **GitHub:** Auf github.com kostenlos registrieren → oben rechts **„+“ → New repository** → Name z. B. `restzeit`,
  **Private** wählen, sonst nichts anhaken → **Create repository**. Gib Claude den Namen (z. B. `deinname/restzeit`),
  dann lädt Claude den Code hoch. Auf den Mac holst du ihn mit der kostenlosen App **GitHub Desktop**.
  Hast du schon ein Repository aus [`Kostenlos-aufs-iPhone.md`](Kostenlos-aufs-iPhone.md) (auch Public), nimm einfach
  das; dieser Schritt ist dann erledigt.
- **Ohne GitHub:** Die ZIP-Datei gut aufbewahren und für Änderungen wieder hochladen.

## 2. Apple Developer Program beitreten

1. Prüfe auf dem iPhone, ob die Zwei-Faktor-Authentifizierung an ist:
   *Einstellungen → [dein Name] → Anmeldung & Sicherheit*.
2. Am einfachsten geht die Anmeldung in der App **Apple Developer** (kostenlos im App Store, für iPhone, iPad und Mac):
   App öffnen → **Account** → mit deinem Apple Account anmelden → Registrierung starten (**Enroll Now**).
   Alternativ im Browser: [developer.apple.com/programs/enroll](https://developer.apple.com/programs/enroll/).
3. **Einzelperson** („Individual“) wählen. Dein vollständiger Name erscheint dann im App Store als Anbieter.
   Als Firma bräuchtest du eine D-U-N-S-Nummer.
4. Ggf. Ausweis fotografieren, Angaben machen, 99 US-Dollar bezahlen.
5. Auf die Bestätigung per E-Mail warten. Das dauert oft 1–2 Tage, bei manchen Wochen.
   Phase 3 kannst du schon vorher erledigen.

## 3. Mac und Xcode einrichten

1. **macOS aktualisieren:** Apple-Menü → *Systemeinstellungen → Allgemein → Softwareupdate*.
   Laut Apple braucht die aktuelle Xcode-Version (27) macOS Tahoe 26.6 oder neuer. Läuft das auf deinem Mac nicht:
   Unter [developer.apple.com/download/all](https://developer.apple.com/download/all/) gibt es ältere Xcode-Versionen.
   Für den Upload in den App Store muss es **mindestens Xcode 26** sein.
2. **Xcode installieren:** Mac App Store → „Xcode“ suchen → **Laden**. Der Download ist mehrere Gigabyte groß;
   halte mindestens 30 GB frei.
3. **Erster Start:** Xcode öffnen, Lizenz bestätigen. Bei der Frage nach Plattformen **iOS** anhaken.
4. **Account verbinden:** *Xcode → Settings…* (⌘,) → **Accounts** → unten links **„+“** → **Apple Account** → anmelden.
   Sobald die Mitgliedschaft aktiv ist, steht dort dein Name als Team, nicht nur „Personal Team“.
5. **Code auf den Mac holen:** ZIP-Datei doppelklicken oder mit GitHub Desktop klonen. Den Ordner z. B. unter
   *Dokumente* ablegen.
6. **Projekt öffnen:** Im Ordner **`Restzeit.xcodeproj`** doppelklicken. Fragt Xcode, ob du dem Projekt vertraust:
   bestätigen. Links erscheint die Dateiliste. Das enthaltene Paket „RestzeitCore“ lädt Xcode automatisch.

## 4. Projekt einstellen

Alle eigenen Einstellungen stehen in einer einzigen Datei.

1. Links in der Dateiliste **Config → Restzeit.xcconfig** anklicken.
2. Diese vier Zeilen ändern bzw. prüfen:

   ```
   RZ_BUNDLE_PREFIX = de.vornamenachname
   DEVELOPMENT_TEAM = ABCDE12345
   RZ_ENABLE_APP_GROUP = YES
   RZ_ENABLE_CLOUDKIT = YES
   ```

   - **`RZ_BUNDLE_PREFIX`**: deine eigene Kennung, rückwärts geschrieben wie eine Internetadresse. Nur Kleinbuchstaben,
     Ziffern, Punkte und Bindestriche, keine Umlaute. Eine eigene Domain brauchst du nicht, die Kennung muss nur
     weltweit einmalig sein. **Nach der Veröffentlichung nie mehr ändern**, sonst ist es für Apple eine neue App.
     Daraus entstehen automatisch:
     - App: `de.vornamenachname.restzeit`
     - Widgets: `de.vornamenachname.restzeit.widgets`
     - App Group: `group.de.vornamenachname.restzeit`
     - iCloud-Container: `iCloud.de.vornamenachname.restzeit`
   - **`DEVELOPMENT_TEAM`**: deine Team-ID (10 Zeichen). Sie steht auf
     [developer.apple.com/account](https://developer.apple.com/account) unter *Membership details*.
   - **`RZ_ENABLE_CLOUDKIT = YES`** schaltet die iCloud-Synchronisierung ein. Damit kommen die Daten nach dem Löschen
     und Neuinstallieren der App automatisch zurück.
3. Speichern (⌘S), dann **Product → Clean Build Folder** (⇧⌘K).
4. **Signing prüfen:** Links ganz oben das blaue Projektsymbol **Restzeit** anklicken → in der Mitte unter **TARGETS**
   „Restzeit“ wählen → Reiter **Signing & Capabilities**:
   - **Automatically manage signing** ist angehakt.
   - **Team** zeigt deinen Namen (nicht „Personal Team“).
   - **Bundle Identifier** zeigt `de.vornamenachname.restzeit`. **Hier nichts eintippen**, nur in der xcconfig ändern.
   - Darunter stehen App Groups, iCloud (CloudKit), Push Notifications und Background Modes.
   - Danach dasselbe beim Target **RestzeitWidgets** prüfen (dort steht nur App Groups).

   Normalerweise legt Xcode App-ID, App Group und iCloud-Container dabei selbst in deinem Developer-Account an.
5. **Rote Fehler bei App Groups oder iCloud?** Dann die Kennungen einmal von Hand anlegen:
   [developer.apple.com/account](https://developer.apple.com/account) → **Certificates, IDs & Profiles** → **Identifiers** → **„+“**
   - **App Groups** → Description „Restzeit“, Identifier `group.de.vornamenachname.restzeit` → Continue → Register
   - noch einmal **„+“** → **iCloud Containers** → Identifier `iCloud.de.vornamenachname.restzeit` → Continue → Register

   Zurück in Xcode auf **Try Again** klicken.
6. **„Failed to register bundle identifier“** heißt: Die Kennung ist schon vergeben. Einen anderen
   `RZ_BUNDLE_PREFIX` wählen.

## 5. Auf deinem iPhone testen

1. iPhone per Kabel anschließen, entsperren, auf **Vertrauen** tippen und den Code eingeben.
2. **Entwicklermodus:** *Einstellungen → Datenschutz & Sicherheit →* ganz unten **Entwicklermodus** → einschalten →
   Neustart → danach **Einschalten** bestätigen. Der Schalter erscheint erst, wenn das iPhone einmal mit Xcode
   verbunden war.
3. In Xcode oben: das Scheme **Restzeit** und als Ziel dein **iPhone** wählen.
4. **⌘R** drücken (oder auf ▶︎ klicken). Beim ersten Mal bereitet Xcode das iPhone vor, das dauert einige Minuten.
   Fragt der Mac nach dem Schlüsselbund: Mac-Passwort eingeben und **Immer erlauben**.
5. **Fehler beim Bauen?** Links die Fehlerliste öffnen (⌘5), die roten Einträge markieren, ⌘C, und in den Chat mit
   Claude einfügen. Gern alle auf einmal.
6. **Durchtesten** (ca. 15 Minuten):
   - Beim Start „Mit Beispielen starten“ wählen und Mitteilungen erlauben.
   - Neue Einträge anlegen: einmalig, fester Rhythmus und „ab Erledigung“.
   - Eine Aufgabe erledigen: Stimmt der nächste Termin?
   - Kalender-Import: auf „Übersicht“ lange auf **„+“** drücken → **Aus Kalender übernehmen**.
   - Widgets auf Home- und Sperrbildschirm hinzufügen, eine Aufgabe im Widget abhaken.
   - *Einstellungen → Datensicherung & iCloud*: Der iCloud-Status zeigt „Aktiv“. **Sicherung exportieren …** ausprobieren.

## 6. iCloud für den App Store freischalten

Builds aus Xcode nutzen die Testumgebung von iCloud („Development“), die App-Store-Version die echte („Production“).
Die Datenstruktur, das „Schema“, muss einmal von Development nach Production übertragen werden.
**Ohne diesen Schritt synchronisiert die App-Store-Version nicht.**

1. In der App auf dem iPhone (aus Xcode gestartet): *Einstellungen → Datensicherung & iCloud* → ganz unten im
   Abschnitt **Entwicklung** auf **iCloud-Schema anlegen** tippen. Warten, bis „iCloud-Schema angelegt“ erscheint
   (bis zu einer Minute). Das iPhone muss dafür in iCloud angemeldet sein. Der Abschnitt fehlt in der App-Store-Version.
2. Im Browser [icloud.developer.apple.com](https://icloud.developer.apple.com) öffnen, anmelden → **CloudKit Database**.
3. Oben den Container `iCloud.de.vornamenachname.restzeit` wählen und die Umgebung **Development**.
4. Links unter **Schema → Record Types** prüfen, ob `CD_CountdownItem`, `CD_ItemCategory` und `CD_CompletionRecord`
   da sind.
5. Links unten **Deploy Schema Changes…** → Übersicht prüfen → **Deploy**.
6. Zur Kontrolle oben auf **Production** umschalten: Die drei Record Types sind jetzt auch dort.

Bei späteren Updates, die das Datenmodell ändern, sagt Claude Bescheid. Dann diese Phase wiederholen.

## 7. Zwei Webseiten: Datenschutz und Support

App Store Connect verlangt zwei öffentlich erreichbare Adressen:

- **Datenschutzerklärung:** Vorlage in [`Datenschutz.md`](Datenschutz.md). Die Platzhalter [Name], [Anschrift],
  [Kontaktadresse] und [Datum] ersetzen.
- **Support-Seite:** Ein paar Sätze reichen, z. B. „Fragen oder Probleme mit Restzeit? Schreib an …“ mit E-Mail-Adresse.

Ohne Programmierkenntnisse und kostenlos geht das z. B. mit Google Sites oder Notion: Seite anlegen, veröffentlichen,
Link kopieren. GitHub Pages geht auch, mit einem kostenlosen GitHub-Konto aber nur aus einem öffentlichen Repository.
Dafür ein eigenes öffentliches Repository nur mit diesen zwei Seiten anlegen, nicht das mit dem Code. Claude kann
die Seiten vorbereiten.

**In diesem Projekt:** Das Repository ist öffentlich, deshalb liegen die fertigen Seiten (Start, Support,
Datenschutz) im eigenen Zweig `gh-pages` und nicht neben dem Code. Sie nennen nur Name und E-Mail, keine Anschrift.
Das ist eine bewusste Entscheidung für die kostenlose Version ohne Werbung und In-App-Käufe: Einstufung als
Nicht-Trader (Phase 8) und kein Impressum. Rechtlich ist das eine Grauzone, im Zweifel beraten lassen. Wird die App
später verkauft oder mit Werbung oder In-App-Käufen versehen, bist du voraussichtlich Trader. Dann zeigt Apple deine
Anschrift (oder ein Postfach mit Nachweis) im Store, und auf den Seiten wird ein Impressum mit ladungsfähiger
Anschrift nötig. Ein Postfach genügt dort nicht.

Einschalten: auf GitHub im Repository **Settings → Pages**, bei **Source** „Deploy from a branch“, **Branch**
`gh-pages` mit Ordner `/ (root)`, dann **Save**. Nach ein bis zwei Minuten sind die Seiten erreichbar unter
`https://wiztyps.github.io/Restzeit/support.html` und `https://wiztyps.github.io/Restzeit/datenschutz.html`.
Dieselben Adressen stehen in der App (*Einstellungen → Über Restzeit*) und in [`AppStore-Texte.md`](AppStore-Texte.md).

Tipp: Die E-Mail-Adresse wird öffentlich. Eine eigene Adresse nur für die App hält dein privates Postfach frei.

## 8. App in App Store Connect anlegen

1. [appstoreconnect.apple.com](https://appstoreconnect.apple.com) öffnen und anmelden. Erscheint oben ein Hinweis auf
   neue Vereinbarungen: lesen und zustimmen. Für kostenlose Apps sind keine Bank- oder Steuerangaben nötig.
2. **EU-Angabe (Digital Services Act):** oben **Business** → Reiter **Agreements** → nach unten zu **Compliance** →
   bei **Digital Services Act** auf **Complete Compliance Requirements**. Dort angeben, ob du „Trader“
   (Unternehmer) bist.
   - Ohne diese Angabe wird die App in der EU nicht angeboten.
   - Als Trader zeigt Apple deine Anschrift, Telefonnummer und E-Mail in der EU öffentlich an und prüft die
     Angaben. Im Apple-Forum berichten Entwickler 2026 von Prüfungen über Wochen, in denen die App in der EU nicht
     verfügbar war.
   - Ob du Trader bist, musst du selbst einschätzen. Bei einer kostenlosen Hobby-App ohne Einnahmen spricht viel
     für „kein Trader“. Im Zweifel rechtlich beraten lassen.
3. **Apps** → blaues **„+“** → **New App**:
   - **Platforms:** iOS
   - **Name:** `Restzeit` (max. 30 Zeichen). Ist er vergeben, eine Variante aus [`AppStore-Texte.md`](AppStore-Texte.md).
   - **Primary Language:** German
   - **Bundle ID:** `de.vornamenachname.restzeit` aus der Liste wählen. Sie erscheint erst, nachdem Xcode in
     Phase 5 einmal auf das iPhone gebaut hat.
   - **SKU:** eine interne Kennung, z. B. `restzeit-001`. Sie ist nirgends öffentlich sichtbar.
   - **User Access:** Full Access
   - **Create**

## 9. App-Seite ausfüllen

Alle Texte zum Kopieren stehen in [`AppStore-Texte.md`](AppStore-Texte.md).

**App Information**
- **Subtitle** (Untertitel)
- **Category:** Productivity (Produktivität)
- **Age Rating:** Fragebogen öffnen und jede Frage mit „Nein“ bzw. „Keine“ beantworten → 4+
- **Content Rights:** Die App zeigt keine Inhalte Dritter → „Nein“

**Pricing and Availability**
- **Price:** 0,00 (Free/Kostenlos)
- **Availability:** alle Länder oder nur ausgewählte, z. B. die deutschsprachigen

**App Privacy**
- **Privacy Policy URL:** die Adresse aus Phase 7
- Bei der Datenerfassung **Get Started** → **„No, we do not collect data from this app“** → Save → **Publish**

**Version 1.0** (links unter „iOS App“)
- **Screenshots** (siehe unten)
- **Promotional Text**, **Description**, **Keywords**
- **Support URL:** die Adresse aus Phase 7. Die Marketing URL leer lassen.
- **Copyright:** z. B. „2026 Vorname Nachname“
- **App Review Information:** „Sign-in required“ **nicht** anhaken. Kontakt mit Name, Telefon und E-Mail (sieht nur
  Apple). Unter **Notes** den Text aus `AppStore-Texte.md` einfügen.
- **Version Release:** *Manually release this version*. So bestimmst du selbst, wann die App erscheint.
- Oben rechts **Save**.

**Screenshots aufnehmen**
1. In Xcode als Ziel einen **Simulator** wählen: das größte „Pro Max“-iPhone in der Liste.
2. **⌘R** → in der App **Mit Beispielen starten**.
3. Im Simulator-Fenster **File → Save Screen** (⌘S). Die Bilder landen auf dem Schreibtisch.
4. Die gewünschten Ansichten nacheinander aufnehmen (Vorschlag in `AppStore-Texte.md`), auch den Home-Bildschirm
   mit Widgets.
5. In App Store Connect bei Version 1.0 in den Bereich für **iPhone 6,9"** ziehen (1 bis 10 Bilder). Passende Größen im
   Hochformat sind 1320 × 2868, 1290 × 2796 oder 1260 × 2736 Pixel. Welche Größen Pflicht sind, zeigt App Store Connect
   direkt im Screenshot-Bereich. Lehnt es ein Bild ab, im Simulator ein Modell mit passender Größe wählen
   (z. B. iPhone 16 Pro Max = 1320 × 2868).

## 10. Hochladen

1. In Xcode oben: Scheme **Restzeit**, Ziel **Any iOS Device (arm64)**.
2. **Product → Archive**. Das dauert einige Minuten. Danach öffnet sich der **Organizer** mit dem neuen Archiv.
3. Archiv markieren → **Distribute App** → **App Store Connect** → **Distribute**. Xcode erstellt beim ersten Mal selbst
   das Verteilungszertifikat und lädt hoch. Fragt der Mac nach dem Schlüsselbund: **Immer erlauben**.
4. Nach dem Upload kommt innerhalb von etwa 5–30 Minuten eine E-Mail, dass der Build verarbeitet ist.
   Erst dann erscheint er in App Store Connect.

Gut zu wissen:
- Die Frage nach Verschlüsselung (Export Compliance) ist schon beantwortet: Die App nutzt nur die Verschlüsselung
  von iOS (HTTPS), in der `Info.plist` steht `ITSAppUsesNonExemptEncryption = NO`.
- Version und Build-Nummer stehen in `Config/Restzeit.xcconfig` (`MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`).
  Xcode zählt die Build-Nummer beim Hochladen normalerweise selbst hoch. Meldet Xcode, dass die Nummer schon
  vergeben ist: `CURRENT_PROJECT_VERSION` um 1 erhöhen und neu archivieren.
- Bei Upload-Fehlern (oft mit „ITMS-…“): Meldung kopieren und Claude schicken.

## 11. Mit TestFlight testen (empfohlen)

TestFlight installiert genau die Version, die Apple prüft, und nutzt die echte iCloud.

1. **Vorher sichern:** In der Xcode-Version der App *Einstellungen → Datensicherung & iCloud →*
   **Sicherung exportieren …** und die Datei in „Dateien“ speichern, z. B. in iCloud Drive.
   Grund: Development und Production sind in iCloud getrennt. Was du bisher eingegeben hast, gibt es in der echten
   iCloud noch nicht.
2. Die Xcode-Version vom iPhone löschen: App-Symbol lange drücken → **App entfernen** → **App löschen**.
3. App Store Connect → deine App → **TestFlight** → bei **Internal Testing** auf **„+“** → Gruppe anlegen (z. B. „Ich“) →
   dich selbst als Tester hinzufügen → den Build zur Gruppe hinzufügen. Für interne Tests prüft Apple nichts vorab.
4. Auf dem iPhone die App **TestFlight** aus dem App Store laden, die Einladung annehmen → **Installieren**.
5. Beim ersten Start **Aus Sicherung wiederherstellen …** wählen und die Datei aus Schritt 1 öffnen.
6. Kurz durchtesten, vor allem Widgets und den iCloud-Status.

## 12. Zur Prüfung einreichen

1. App Store Connect → deine App → Version **1.0** → Abschnitt **Build** → Build hinzufügen und auswählen.
2. Oben rechts **Add for Review**. Fehlt noch eine Angabe, zeigt App Store Connect sie an.
3. Danach **Submit to App Review**.
4. Der Status wechselt von **Waiting for Review** über **In Review** zu **Pending Developer Release**, meist innerhalb
   von 24 Stunden. Die App **App Store Connect** fürs iPhone meldet jede Änderung.
5. **Abgelehnt?** Das passiert beim ersten Mal häufig. Die Begründung steht in App Store Connect unter **App Review**.
   Kopiere sie zu Claude. Nach der Korrektur einen neuen Build hochladen (Phase 10) und erneut einreichen.

## 13. Veröffentlichen

1. Bei „Pending Developer Release“ auf **Release This Version** klicken.
2. Bis die App im App Store zu finden ist, können bis zu 24 Stunden vergehen.
3. Die TestFlight-Version auf deinem iPhone ersetzt du einfach durch die App-Store-Version. Deine Daten bleiben,
   weil beide die echte iCloud nutzen.

---

## Updates mit Claude

1. Neue Sitzung mit Claude starten (mit dem GitHub-Repository oder der ZIP-Datei) und die Änderung beschreiben.
   Claude ändert den Code und erhöht `MARKETING_VERSION`, z. B. auf 1.1.
2. Auf dem Mac den neuen Stand holen (GitHub Desktop: **Fetch origin**, dann **Pull origin**) und auf dem iPhone
   testen (Phase 5).
3. Ändert sich das Datenmodell, sagt Claude Bescheid. Dann Phase 6 wiederholen, **bevor** das Update erscheint.
4. Archivieren und hochladen (Phase 10).
5. App Store Connect → deine App → links neben „iOS App“ auf **„+“** → neue Versionsnummer (z. B. 1.1) →
   **What's New in This Version** ausfüllen → Build wählen → einreichen (Phase 12).
6. Die Mitgliedschaft jedes Jahr verlängern (automatische Verlängerung lässt sich einschalten). Läuft sie aus,
   verschwindet die App aus dem App Store. Bereits installierte Apps funktionieren weiter.

## Kein eigener Mac?

- **Mac leihen:** Für die erste Veröffentlichung reichen 1–2 Abende. Für jedes Update brauchst du wieder einen Mac,
  außer mit Xcode Cloud oder GitHub Actions (siehe unten).
- **Mac in der Cloud mieten:** Anbieter vermieten Macs per Fernzugriff, stundenweise oder monatlich. Dein iPhone lässt
  sich daran nicht per Kabel anschließen. Du testest dann im Simulator; die Schaltfläche aus Phase 6 funktioniert
  dort auch (im Simulator unter *Einstellungen* bei iCloud anmelden). Auf dem iPhone testest du über TestFlight.
- **Xcode Cloud** (von Apple, 25 Stunden pro Monat inklusive): baut die App und lädt sie hoch, sobald neuer Code auf
  GitHub liegt. Die Einrichtung braucht einmal Xcode auf einem Mac.
- **GitHub Actions:** GitHub kann die App auch ohne deinen Mac bauen und zu TestFlight hochladen. Dafür braucht es einen
  API-Schlüssel aus App Store Connect. Claude kann das einrichten.

## Wenn etwas schiefgeht

| Meldung oder Problem | Lösung |
|---|---|
| „Signing for "Restzeit" requires a development team“ | Team-ID in `Config/Restzeit.xcconfig` eintragen oder unter *Signing & Capabilities* das Team wählen |
| „Failed to register bundle identifier“ | Die Kennung ist vergeben: anderen `RZ_BUNDLE_PREFIX` wählen |
| Rote Fehler bei App Groups oder iCloud | Kennungen von Hand anlegen (Phase 4, Schritt 5), dann *Try Again* |
| Entwicklermodus fehlt in den iPhone-Einstellungen | iPhone per Kabel mit dem Mac verbinden, Xcode geöffnet lassen |
| iCloud-Status „Kein iCloud-Account angemeldet“ | Auf dem iPhone in iCloud anmelden |
| Die App-Store-Version synchronisiert nicht | Phase 6 fehlt oder wurde nach einer Modelländerung nicht wiederholt |
| Die Bundle-ID fehlt beim Anlegen in App Store Connect | Zuerst einmal aus Xcode auf das iPhone bauen (Phase 5) |
| Der Build erscheint nicht in App Store Connect | Auf die E-Mail nach der Verarbeitung warten, auch im Spam-Ordner nachsehen |
| Der Name „Restzeit“ ist vergeben | Eine Variante aus `AppStore-Texte.md` nehmen |
| Alles andere | Meldung kopieren und Claude schicken |

## Rechtliches in Kürze

Keine Rechtsberatung, nur Hinweise:

- Die **Datenschutzerklärung** ist Pflicht. Die Vorlage nennt dich mit Anschrift als Verantwortlichen.
- Die **Trader-Angabe** für die EU ist Pflicht (Phase 8).
- Ob du zusätzlich ein **Impressum** brauchst, hängt davon ab, ob dein Angebot als geschäftsmäßig gilt.
  Im Zweifel kurz prüfen lassen.

## Quellen

- [Apple Developer Program: Anmeldung](https://developer.apple.com/programs/enroll/)
- [Upload-Voraussetzungen (Xcode 26 seit 28. April 2026)](https://developer.apple.com/news/upcoming-requirements/?id=04282026a)
- [Aktuelle Xcode-Versionen und macOS-Voraussetzungen](https://developer.apple.com/support/xcode/)
- [Screenshot-Größen](https://developer.apple.com/help/app-store-connect/reference/screenshot-specifications/)
- [Builds hochladen](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/)
- [Digital Services Act in App Store Connect](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements)
- [Prüfzeiten über die Feiertage](https://developer.apple.com/news/?id=xpkhwg3l)
- [iCloud-Schema für SwiftData anlegen](https://developer.apple.com/documentation/swiftdata/syncing-model-data-across-a-persons-devices)
- [Xcode Cloud](https://developer.apple.com/xcode-cloud/)
- [Verlängerung der Mitgliedschaft](https://developer.apple.com/help/account/membership/renewal/)
