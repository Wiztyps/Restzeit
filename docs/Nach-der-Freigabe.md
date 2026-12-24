# Wenn Version 1.1 genehmigt ist

Alles hier ist vorbereitet. Für keinen Schritt braucht es eine neue Version oder einen neuen Build.

**Am einfachsten:** Im Projekt „Yukon privat“ (in diesem oder einem neuen Chat) schreiben:

> Taskpilot 1.1 ist genehmigt. Arbeite mit mir docs/Nach-der-Freigabe.md ab.

Claude braucht dafür den Browser in der Claude-App auf dem Mac. Du meldest dich dort einmal selbst bei App Store Connect an.
Alles geht aber auch ohne Claude, die Schritte stehen unten.

| | Schritt | Dauer | Prüfung durch Apple |
|---|---|---|---|
| 1 | Version 1.1 freigeben | 1 Minute | nein |
| 2 | Die 24 neuen Bilder einreichen | 5 Minuten | ja, meist ein bis zwei Tage |
| 3 | Kopfzeile und Suchbild tauschen | 5 Minuten | nein |
| 4 | Neue Bildschirmfotos einsetzen | 15 Minuten | nein, höchstens noch einmal kurz |
| 5 | Webseiten umziehen, GitHub auf privat | 15 Minuten | nein |
| 6 | Code aufräumen | 5 Minuten | nein |

Schritt 1 und 2 am selben Tag, Schritt 3 und 4, sobald die Bilder genehmigt sind. Schritt 5 und 6 haben Zeit.

## 1. Version 1.1 freigeben

Die E-Mail von Apple abwarten. Dann App Store Connect → Taskpilot → links **1.1** → die Version veröffentlichen. Bis sie überall zu
sehen ist, vergehen bis zu 24 Stunden. Vorher am besten Build 2 kurz über TestFlight testen (Launch-Anleitung, Phase 11).

Lehnt Apple ab oder fragt nach: die Nachricht unter **App-Prüfung** kopieren und Claude schicken.

## 2. Die 24 neuen Bilder einreichen

Die Dateien liegen in [`Store-Bilder/Neue-Seite`](Store-Bilder/Neue-Seite), auf dem Mac also im Projektordner unter
`docs/Store-Bilder/Neue-Seite` (vorher in Xcode **Integrate → Pull…**). Ihre Namen beginnen mit `neu-`.

1. Links **Inhalts-Mediathek** → im Suchfeld `neu-` eingeben. Stehen dort weniger als 24, die fehlenden hochladen: blaues **Plus** →
   **App-Vorschauen und Bildschirmfotos hochladen** für `neu-de-…` und `neu-en-…`, **Kreativ-Inhalte hochladen** für Kopfzeile und Suchbild.
2. Oben rechts **Bearbeiten** → alle 24 anhaken → **Zur Prüfung hinzufügen** → neue Übermittlung, Plattform iOS →
   **Zur Prüfung übermitteln**.

Erst einreichen, wenn 1.1 genehmigt ist: Apple vergleicht einzelne Bilder mit der zuletzt genehmigten Version. Das wäre vorher noch
1.0, und dort fehlt vieles, was die Bilder zeigen.

## 3. Kopfzeile und Suchbild tauschen

| Feld | Deutsch | Englisch |
|---|---|---|
| Kopfzeile, 3840 × 1646 | `neu-kopfzeile-deutsch.png` | `neu-kopfzeile-englisch.png` |
| Suchergebnisse, 3840 × 2560 | `neu-suchbild-deutsch.png` | `neu-suchbild-englisch.png` |

1. Links die veröffentlichte Version öffnen → **Kopfzeile und Suchergebnisse** → Feld **Kopfzeile** → **Inhalte durchsuchen** → Bild
   wählen → **Weiter** → veröffentlichen. Dasselbe im Feld **Suchergebnisse**.
2. Oben rechts auf **Englisch (USA)** umstellen und beides wiederholen.

Das Suchbild steht in den Suchergebnissen anstelle der ersten drei Bildschirmfotos. Gefällt es dir dort nicht, lässt es sich jederzeit
wieder entfernen.

## 4. Neue Bildschirmfotos einsetzen

Bildschirmfotos einer veröffentlichten Version lassen sich nicht direkt tauschen. Der Umweg ohne neue Version ist ein Test:

1. Links **Produktseitenoptimierung** → **Test erstellen**. Verweisname „Neue Bilder“, Anzahl der Gestaltungen **1**, bei
   *Lokalisierungen* auf **Bearbeiten** und Deutsch und Englisch (USA) wählen → **Test erstellen**.
2. In der Gestaltung **App-Vorschauen und Bildschirmfotos** öffnen, die alten Bilder entfernen, dann **Inhalte durchsuchen** und
   `neu-de-01` bis `neu-de-10` in dieser Reihenfolge wählen. Auf Englisch umstellen, dort `neu-en-01` bis `neu-en-10`.
3. Den Test starten. Bietet App Store Connect das nicht an, sondern **Zur Prüfung hinzufügen**: noch einmal einreichen und auf die
   Genehmigung warten.
4. Danach beim Test zur Gestaltung scrollen und sie **auf die aktuelle Produktseite anwenden**. Damit endet der Test, und alle sehen die
   neuen Bilder. Rückgängig machen lässt sich das nicht, mit einem weiteren Test oder der nächsten Version aber wieder ändern.

Kommt ohnehin eine neue Version, geht es einfacher: die Bilder dort unter **App-Vorschauen und Bildschirmfotos** auswählen.

## 5. Webseiten umziehen, GitHub auf privat

Mit einem kostenlosen GitHub-Konto verschwinden die Datenschutz- und die Support-Seite, sobald `Restzeit` privat ist. App und App
Store verweisen darauf. Deshalb zuerst umziehen, die Adressen bleiben dabei gleich:

1. Auf github.com anmelden → **New repository** → Name genau **`wiztyps.github.io`** → **Public** → **Create repository**.
2. **uploading an existing file** → den Ordner `Restzeit` aus `webseiten-umzug` (in der Übergabe-ZIP) in das Feld ziehen →
   **Commit changes**. Er enthält `index.html`, `support.html` und `datenschutz.html`.
3. **Settings → Pages**: Quelle *Deploy from a branch*, Zweig `main`, Ordner `/ (root)`. Ein bis zwei Minuten warten.
4. Im Repository `Restzeit`: **Settings → General → Danger Zone → Change visibility → Make private**.
5. Nach ein paar Minuten beide Adressen öffnen. Kommt nach einer Viertelstunde noch „404“: `Restzeit` wieder auf *Public* stellen und
   Claude fragen.
   - https://wiztyps.github.io/Restzeit/support.html
   - https://wiztyps.github.io/Restzeit/datenschutz.html
6. Xcode fragt beim nächsten **Pull** nach der GitHub-Anmeldung (*Settings → Accounts*). In Claude bei der GitHub-Verbindung beide
   Repositorys freigeben, sonst kann Claude nicht weiterarbeiten.

## 6. Code aufräumen

Macht Claude nach deinem Ja: `version-1.1` nach `main` übernehmen. Der Push startet einmal „IPA bauen“. Bei einem privaten Repository
zählt das auf die kostenlosen Minuten, deshalb den Ablauf danach auf *nur von Hand* umstellen.

Vom Bildermachen sind 16 Zweige übrig, deren Namen mit `store-bilder` oder `roh` anfangen. Sie stören nicht, und alles Wichtige daraus
liegt im Zweig `werkstatt`. Löschen kannst nur du: auf github.com im Repository auf **Branches** und jeweils auf den Papierkorb.

## Offene Kleinigkeiten

- Dein Name steht in der Fußzeile der drei Webseiten. In der Datenschutzerklärung muss er stehen, in der Fußzeile nicht.
- Vertrieb in Festlandchina: Apple will bis zum 31. Januar 2027 zwei Erklärungen. Wer dort nicht anbieten möchte, nimmt China unter
  **Preise und Verfügbarkeit** heraus.
- Ab April 2027 verlangt Apple Bildschirmfotos vom iPhone Duo, wenn die App mit dem SDK von iOS 27.1 oder neuer gebaut ist.
