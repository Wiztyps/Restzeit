#!/bin/bash
# Gibt die ganze Store-Seite aus: store_ausgeben.sh [Aufnahmen] [Ziel]. Ergebnis: <Ziel>/neu-*.png, fertig für App Store Connect.
set -euo pipefail
ROH="${1:-/home/claude/store11/roh}"; ZIEL="${2:-/home/claude/store11/fertig}"; TMP="$(mktemp -d)"
cd /home/claude/design/src
node store.mjs "$ROH" "$TMP/seiten"
mkdir -p "$ZIEL"
for SP in de en; do
  python3 -I store_bild.py 1206 2622 "$TMP/$SP" "$TMP/seiten/$SP"/*.html
  for B in "$TMP/$SP"/*.png; do cp "$B" "$ZIEL/neu-$SP-$(basename "$B")"; done
done
python3 -I store_bild.py 3840 1646 "$TMP/breit" "$TMP"/seiten/kopfzeile-*.html
python3 -I store_bild.py 3840 2560 "$TMP/breit" "$TMP"/seiten/suchbild-*.html
for P in de:deutsch en:englisch; do
  cp "$TMP/breit/kopfzeile-${P%%:*}.png" "$ZIEL/neu-kopfzeile-${P##*:}.png"
  cp "$TMP/breit/suchbild-${P%%:*}.png" "$ZIEL/neu-suchbild-${P##*:}.png"
done
ls "$ZIEL" | wc -l
