#!/bin/bash
# Richtet die Werkstatt für Taskpilot unter Linux ein: Code, Werkzeuge, Entwurf. Auf dem Mac ist das nicht nötig.
#
#   git clone -b werkstatt https://github.com/Wiztyps/Restzeit werkstatt && bash werkstatt/einrichten.sh [Zielordner]
#
# Vorgabe für den Zielordner: /home/claude. Liegt daneben code-verlauf.bundle (Übergabe-ZIP), kommt der Code von dort.
# Danach einmal: bash werkzeuge/swift-installieren.sh   (Swift für Tests und Typprüfung, rund 500 MB)
set -euo pipefail
QUELLE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "${1:-/home/claude}"; ZIEL="$(cd "${1:-/home/claude}" && pwd)"
NETZ="https://github.com/Wiztyps/Restzeit"
CODE="$NETZ"; [ -f "$QUELLE/code-verlauf.bundle" ] && CODE="$QUELLE/code-verlauf.bundle"

for ordner in restzeit restzeit-v10 restzeit-site tools stubs design; do
  if [ -e "$ZIEL/$ordner" ]; then echo "$ZIEL/$ordner gibt es schon. Bitte einen leeren Zielordner angeben." >&2; exit 1; fi
done

echo "1/4 Code mit Verlauf ($CODE)"
git clone -q -b version-1.1 "$CODE" "$ZIEL/restzeit"
cd "$ZIEL/restzeit"
git branch -q main origin/main 2>/dev/null || true
git branch -q gh-pages origin/gh-pages
git remote set-url origin "$NETZ"
# Stand von Version 1.0: Daraus nimmt make_project.py die Kennungen der Projektdatei.
git worktree add -q --detach "$ZIEL/restzeit-v10" 862552a
# Webseiten: Zweig gh-pages, so wie die Seiten online sind
git worktree add -q "$ZIEL/restzeit-site" gh-pages

echo "2/4 Werkzeuge"
cp -R "$QUELLE/werkzeuge/tools" "$QUELLE/werkzeuge/stubs" "$ZIEL/"

echo "3/4 Entwurf und Store-Bilder"
mkdir -p "$ZIEL/design/shots" "$ZIEL/design/shots3" "$ZIEL/design/project"
cp -R "$QUELLE/entwurf/quellen" "$ZIEL/design/src"
cp -R "$QUELLE/entwurf/tafeln" "$ZIEL/design/project2"
cp -R "$QUELLE/entwurf/schriften" "$ZIEL/design/fonts"
if [ -d "$QUELLE/store" ]; then mkdir -p "$ZIEL/store11" && cp -R "$QUELLE/store/roh" "$ZIEL/store11/roh"; fi
if [ "$ZIEL" != /home/claude ]; then
  grep -rlF /home/claude "$ZIEL/tools" "$ZIEL/stubs" "$ZIEL/design/src" | xargs sed -i "s#/home/claude#$ZIEL#g"
fi
( cd "$ZIEL/design/fonts" && npm ci --silent --no-audit --no-fund ) || echo "   Schriften nicht geladen, Bilder zeigen dann eine Ersatzschrift."

echo "4/4 App-Symbole als Vektorgrafik (/tmp/icons, gebraucht von make_site.py)"
( cd "$ZIEL/design/src" && node export_icons.mjs >/dev/null )

echo "Fertig in $ZIEL."
