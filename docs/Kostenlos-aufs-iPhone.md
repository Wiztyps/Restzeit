# Taskpilot kostenlos auf dein iPhone

Für dich selbst: ohne Apple Developer Program und ohne eigenen Mac, nur mit einem kostenlosen Apple Account.
Für den App Store (für andere Menschen) gibt es keinen kostenlosen Weg, dafür siehe [`Launch-Anleitung.md`](Launch-Anleitung.md).

## Das Wichtigste vorab

- **Kosten:** 0 €.
- **Du brauchst:**
  - dein iPhone mit iOS 18 oder neuer;
  - **einmalig** für etwa 30 Minuten einen Computer mit Windows, macOS oder Linux, gern geliehen, dazu ein USB-Kabel;
  - einen kostenlosen GitHub-Account.
- **So funktioniert es:**
  - GitHub baut die App auf seinen Servern zu einer Installationsdatei (`Restzeit.ipa`).
  - Das Programm **SideStore** auf dem iPhone signiert und installiert sie mit deinem Apple Account.
  - Den Computer brauchst du nur, um SideStore einmal einzurichten.
- **Einschränkungen:**
  - **Alle 7 Tage** muss die App erneuert werden. SideStore macht das im Hintergrund oder auf Knopfdruck.
    Ist sie abgelaufen, startet sie nicht, deine Daten bleiben aber erhalten.
  - **Kein iCloud-Sync.** Deine Daten schützt stattdessen die automatische Sicherung in einen iCloud-Drive-Ordner.
  - **Widgets** zeigen möglicherweise nur einen Hinweis statt deiner Termine, und das **Teilen an Taskpilot** geht dann nicht.
    Mit kostenlosem Account ist das nicht sicher.
  - Höchstens **3** so installierte Apps gleichzeitig; SideStore selbst zählt mit.
- **SideStore** ist ein Open-Source-Werkzeug, nicht von Apple. Die Schritte unten folgen den Anleitungen der
  SideStore-Community. Bildschirme und Bezeichnungen können abweichen; im Zweifel gilt, was die Programme anzeigen.

## Teil 1: GitHub (am iPhone, ca. 5 Minuten)

1. In Safari **github.com** öffnen → **Sign up** → Konto anlegen.
2. Oben rechts **„+“ → New repository** → Name `restzeit` → **Public** → **Create repository**.
   Public heißt: Jeder kann den Code sehen. Er enthält keine persönlichen Daten.
   **Private** geht auch; dann zählt jeder Bau gegen das monatliche Freikontingent von GitHub.
3. Claude den Namen nennen (z. B. `deinname/restzeit`). Fehlt Claude noch der Zugriff, sagt es dir, was zu tun ist
   (GitHub mit Claude verbinden und der Claude-App das Repository freigeben). Dann lädt Claude den Code hoch.
4. GitHub baut die App automatisch. Der Bau selbst dauert nur wenige Minuten; manchmal wartet er vorher eine Weile
   auf einen freien Mac-Server. Fertig ist sie, wenn im Repository unter **Releases** der Eintrag
   **„Neuester Build“** mit der Datei `Restzeit.ipa` steht.
   Schlägt der Bau fehl, sieht Claude die Fehlermeldungen und korrigiert den Code.

## Teil 2: SideStore einrichten (einmalig, ca. 30 Minuten, mit Computer)

**Tipp zur Sicherheit:** iloader und SideStore wollen dein Apple-Account-Passwort. Viele legen dafür eine zweite
Apple-ID an (kostenlos auf account.apple.com). Deine Sicherungen in iCloud Drive laufen trotzdem über den
normalen Account auf deinem iPhone.

1. **iPhone:** die App **LocalDevVPN** aus dem App Store laden, öffnen, verbinden und das VPN-Profil erlauben.
   SideStore braucht dieses VPN zum Installieren und Erneuern.
2. **Computer:** das Programm **iloader** von [iloader.app](https://iloader.app) oder
   [github.com/nab138/iloader/releases](https://github.com/nab138/iloader/releases) laden und installieren.
   Unter Windows vorher **iTunes** installieren (für die USB-Verbindung); macOS hat alles Nötige an Bord.
3. iPhone per Kabel anschließen, entsperren und auf **Vertrauen** tippen.
4. iloader öffnen → mit dem Apple Account anmelden → **SideStore** installieren. iloader richtet dabei auch die
   Kopplungsdatei („pairing file“) ein.
5. **iPhone:** *Einstellungen → Datenschutz & Sicherheit → Entwicklermodus* einschalten → Neustart → bestätigen.
6. **iPhone:** *Einstellungen → Allgemein → VPN & Geräteverwaltung* → unter „Entwickler-App“ deinen Apple Account
   antippen → **Vertrauen**.
7. SideStore öffnen (LocalDevVPN verbunden) und den Anweisungen folgen, u. a. Anmeldung mit dem Apple Account.

Ab jetzt brauchst du den Computer nicht mehr.

## Teil 3: Taskpilot installieren

1. **iPhone:** In Safari `github.com/deinname/restzeit/releases` öffnen (bei einem privaten Repository vorher
   anmelden) → **Neuester Build** → `Restzeit.ipa` antippen und laden. Die Datei liegt dann in der App *Dateien*
   unter *Downloads*.
2. LocalDevVPN verbinden.
3. **SideStore** → **My Apps** → **„+“** → `Restzeit.ipa` auswählen. SideStore installiert die App.
4. Taskpilot öffnen, Mitteilungen erlauben, mit Beispielen oder leer starten.
5. **Gleich die Sicherung einschalten:** *Einstellungen → Sicherung und iCloud →* **Automatisch sichern** einschalten →
   **Eigenen Ordner wählen …** → in iCloud Drive einen Ordner „Taskpilot“ anlegen und wählen.

## Alle 7 Tage

- SideStore erneuert die App im Hintergrund, solange LocalDevVPN verbunden ist.
- Sicherer: einmal pro Woche SideStore öffnen → **My Apps** → **Refresh All**.
- Ist die App doch abgelaufen: **nicht löschen!** SideStore öffnen und erneuern, dann sind alle Daten wieder da.

## Updates

Claude ändert den Code und lädt ihn zu GitHub hoch. GitHub baut die neue `Restzeit.ipa` (Teil 1, Schritt 4).
Neue Datei laden und in SideStore wieder über **„+“** installieren. Deine Daten bleiben erhalten.

## Wenn etwas schiefgeht

- **Bau auf GitHub fehlgeschlagen** (rotes ✗ unter *Actions*): Claude Bescheid sagen, Claude liest die Meldungen selbst.
- **Bau wartet sehr lange** („Waiting for a runner …“ unter *Actions*): Die Mac-Server von GitHub sind zeitweise
  ausgelastet, das kann auch mal eine halbe Stunde und mehr dauern. Einmal half es, ein privates Repository auf
  **Public** umzustellen (*Settings → General → Danger Zone → Change visibility*).
- **iloader- oder SideStore-Fehler:** die Meldung kopieren oder abfotografieren und Claude schicken. Hilfe gibt es auch
  bei den [iloader-Issues](https://github.com/nab138/iloader/issues).
- **Datenverlust vermeiden:** Die automatische Sicherung (Teil 3, Schritt 5) ist dein Netz. Nach einer Neuinstallation
  beim Start **Aus Sicherung wiederherstellen** wählen.

Von Diensten, die Apps ganz ohne Computer mit fremden oder gekauften Zertifikaten installieren, rate ich ab:
Sie sind unsicher und werden oft von Apple gesperrt.

## Später doch in den App Store?

Der Code bleibt derselbe. Mit dem Developer Program folgst du [`Launch-Anleitung.md`](Launch-Anleitung.md).
Die Daten aus der kostenlosen Version nimmst du per Sicherung mit.
