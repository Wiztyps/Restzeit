# Werkstatt für Taskpilot

Claudes Werkzeuge zur App Taskpilot (Repository `Restzeit`). Für die App selbst wird hiervon nichts gebraucht, Xcode arbeitet nur mit
dem Zweig `version-1.1` bzw. `main`.

```bash
git clone -b werkstatt https://github.com/Wiztyps/Restzeit werkstatt
bash werkstatt/einrichten.sh                       # Code, Werkzeuge und Entwurf unter /home/claude
bash werkstatt/werkzeuge/swift-installieren.sh     # einmalig: Swift 6.0.3 unter /opt/swift6, rund 500 MB
```

| Ordner | Inhalt |
|---|---|
| `werkzeuge/tools` | Projektdatei, Textkataloge, Webseiten und Store-Bilder erzeugen |
| `werkzeuge/stubs` | nachgebaute Apple-Schnittstellen für die Typprüfung ohne Mac |
| `entwurf/quellen` | Vorlagen aller Ansichten, App-Symbole und Bilder für den App Store |
| `entwurf/tafeln` | die 61 fertigen Tafeln |
| `store/roh` | echte Aufnahmen aus der App, deutsch und englisch, für die Store-Bilder |
| `aufnahmen` | Patch und Ablauf, mit denen GitHub-Macs diese Aufnahmen machen |

Wie alles zusammenhängt, welche Entscheidungen gelten und was als Nächstes kommt, steht im Claude-Projekt „Yukon privat“ im Dokument
`claude/taskpilot.md` und in der Übergabe-ZIP in `UEBERGABE.md`.

## Neue Aufnahmen für den App Store

```bash
cd /home/claude/restzeit && git switch -c store-bilder version-1.1
git apply /home/claude/werkstatt/aufnahmen/store-bilder.patch && git add -A && git commit -m "Aufnahmen für den App Store"
git push origin store-bilder                      # startet den Ablauf, vorher den Nutzer fragen
bash /home/claude/tools/roh_holen.sh <leerer Ordner mit git init>     # zeigt die Protokolle, holt Zwischenstände
```

Der Ablauf baut die App auf GitHub-Macs, nimmt rund 20 Seiten je Sprache auf und legt sie laufend in den Zweigen `roh-de-seiten` und
`roh-en-seiten` ab. Danach nach `store11/roh/{de,en}` übernehmen, die Zweige löschen, `store_ausgeben.sh` laufen lassen.

- Solange das Repository öffentlich ist, kostet das nichts. In einem privaten zählen Mac-Läufe auf die kostenlosen Minuten.
- Den Patch nie in `version-1.1` oder `main` übernehmen: Er enthält Kopien der Widgets und Änderungen, die nur für die Bilder da sind.
- Seiten und Farben stehen als Liste in `aufnehmen.sh`, die Beispieldaten in `ScreenshotMode.swift` (beides auch in `aufnahmen/zum-lesen`).
- `store/roh/{de,en}/widgets.png` ist zusammengesetzt, siehe `entwurf/quellen/store_home.py`. Die reine Aufnahme heißt `widgets-roh.png`.
