#!/bin/bash
# Aufnahmen für den App Store auf einem Mac bei GitHub: aufnehmen.sh <Zielordner> <de|en> <seiten|widgets>
# Ergebnis: <Ziel>/<Sprache>/*.png und <Ziel>/protokoll.txt. Ist ABLAGE gesetzt, landet jeder Zwischenstand gleich im Zweig ZWEIG.
set -uo pipefail
AUS="$1"; SPRACHE="$2"; TEIL="$3"; mkdir -p "$AUS/$SPRACHE"
exec > >(tee -a "$AUS/protokoll.txt") 2>&1
HIER="$(cd "$(dirname "$0")" && pwd)"; WURZEL="$(cd "$HIER/../.." && pwd)"; TMP="$(mktemp -d)"; ORDNER="$AUS/$SPRACHE"
cd "$WURZEL"
if [ "$SPRACHE" = de ]; then KUERZEL=de-DE; REGION=de_DE; TASTEN="de_DE@sw=QWERTZ-German;hw=Automatic"; else KUERZEL=en-US; REGION=en_US; TASTEN="en_US@sw=QWERTY;hw=Automatic"; fi

monoton() { python3 -c 'import time; print(int(time.monotonic()))'; }
START="$(monoton)"
ablegen() {
    [ -n "${ABLAGE:-}" ] || return 0
    ( cd "$AUS" && { [ -d .git ] || { git init -q -b "$ZWEIG"; git config user.name Claude; git config user.email noreply@anthropic.com; }; } \
        && git add -A && git commit -q -m "$1" && git push -q --force "$ABLAGE" "HEAD:refs/heads/$ZWEIG" ) >/dev/null 2>&1
}
schritt() { echo; echo "== [$(( $(monoton) - START )) s] $*"; sleep 1; ablegen "$*"; }

# --- Uhr -----------------------------------------------------------------------------------------------------------
# Die Bilder sollen an einem ruhigen Dienstag im Mai um 9:41 Uhr entstehen, nicht nachts an Weihnachten. Mit falscher Uhr verliert
# GitHub aber die Verbindung zum Rechner. Deshalb gilt die Zielzeit nur für die Sekunden rund um jede Aufnahme.
ZIELZEIT="2026-05-19 09:41:10"
VERSTELLT=""
uhr_stellen() {
    ECHT="$(date +%s)"; MONO="$(monoton)"
    sudo date "$(date -j -f '%Y-%m-%d %H:%M:%S' "$ZIELZEIT" '+%m%d%H%M%Y.%S')" >/dev/null && VERSTELLT=1
}
uhr_zurueck() {
    [ -n "$VERSTELLT" ] || return 0
    sudo date "$(date -r $(( ECHT + $(monoton) - MONO )) '+%m%d%H%M%Y.%S')" >/dev/null; VERSTELLT=""
}
trap uhr_zurueck EXIT

schritt "Rechner"
sudo systemsetup -settimezone Europe/Berlin >/dev/null 2>&1; sudo systemsetup -setusingnetworktime off >/dev/null 2>&1
echo "$(date) $(sw_vers -productVersion) $(uname -m) $(sysctl -n hw.ncpu) Kerne"
XCODE="$(ls -d /Applications/Xcode_2[67]*.app 2>/dev/null | grep -vi beta | sort -V | tail -1)"
[ -n "$XCODE" ] && sudo xcode-select -s "$XCODE"
xcodebuild -version | tr '\n' ' '; echo; xcrun simctl list runtimes | grep -i ios

schritt "Simulator anlegen"
LAUFZEIT="$(xcrun simctl list runtimes -j | python3 -c 'import json,sys; r=[x for x in json.load(sys.stdin)["runtimes"] if x["isAvailable"] and x["identifier"].split(".")[-1].startswith("iOS")]; r.sort(key=lambda x:[int(n) for n in x["version"].split(".")]); print(r[-1]["identifier"] if r else "")')"
UDID=""
for GERAET in iPhone-18-Pro iPhone-17-Pro iPhone-16-Pro; do
    UDID="$(xcrun simctl create "Store" "com.apple.CoreSimulator.SimDeviceType.$GERAET" "$LAUFZEIT" 2>/dev/null)" && [ -n "$UDID" ] && break
    UDID=""
done
echo "$GERAET $LAUFZEIT $UDID"
[ -n "$UDID" ] || exit 1
EINSTELLUNGEN="$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Library/Preferences"; mkdir -p "$EINSTELLUNGEN"
plist() { printf '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0"><dict>%s</dict></plist>\n' "$2" >"$EINSTELLUNGEN/$1.plist"; }
plist .GlobalPreferences "<key>AppleLanguages</key><array><string>$KUERZEL</string></array><key>AppleLocale</key><string>$REGION</string><key>AppleKeyboards</key><array><string>$TASTEN</string><string>emoji@sw=Emoji</string></array>"
plist com.apple.keyboard.ContinuousPath "<key>KeyboardContinuousPathEnabled</key><false/>"
# Der Start dauert beim ersten Mal lange, das Bauen auch: beides gleichzeitig.
( xcrun simctl bootstatus "$UDID" -b >"$TMP/start.log" 2>&1; echo "gestartet nach $(( $(monoton) - START )) s" >>"$TMP/start.log" ) & STARTER=$!

schritt "App bauen"
SPAREN=(COMPILER_INDEX_STORE_ENABLE=NO DEBUG_INFORMATION_FORMAT=dwarf ONLY_ACTIVE_ARCH=YES)
xcodebuild build -project Restzeit.xcodeproj -scheme Restzeit -configuration Debug -destination "platform=iOS Simulator,id=$UDID" \
    -derivedDataPath "$TMP/app" "${SPAREN[@]}" >"$TMP/app.log" 2>&1 || { grep -E "error:" "$TMP/app.log" | sort -u | head -30; tail -20 "$TMP/app.log"; ablegen "Bauen gescheitert"; exit 1; }
APP="$TMP/app/Build/Products/Debug-iphonesimulator/Restzeit.app"
KENNUNG="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist")"
echo "$KENNUNG $(codesign -d --entitlements - "$APP" 2>/dev/null | grep -a -o 'group[.a-z]*' | sort -u | tr '\n' ' ')"

# Die fertige App mit ablegen, dann muss ein weiterer Durchgang sie nicht noch einmal bauen.
[ "$TEIL" = seiten ] && ditto -c -k --keepParent "$APP" "$AUS/app.zip" && ls -la "$AUS/app.zip"

LAUF=""
if [ "$TEIL" = widgets ]; then
    schritt "Bedienung bauen"
    xcodebuild build-for-testing -project "$HIER/bedienung/Bedienung.xcodeproj" -scheme Bedienung -destination "platform=iOS Simulator,id=$UDID" \
        -derivedDataPath "$TMP/ui" "${SPAREN[@]}" >"$TMP/ui.log" 2>&1 || { grep -E "error:" "$TMP/ui.log" | sort -u | head; tail -15 "$TMP/ui.log"; }
    LAUF="$(ls "$TMP"/ui/Build/Products/*.xctestrun 2>/dev/null | head -1)"; echo "${LAUF:-keine Bedienung}"
fi

schritt "Auf den Simulator warten"
wait "$STARTER"; tail -3 "$TMP/start.log"
WERT="$(xcrun simctl spawn "$UDID" defaults read "Apple Global Domain" AppleLanguages 2>/dev/null | tr -d '\n ()"')"; echo "Sprache des iPhones: $WERT"
case "$WERT" in
    "$KUERZEL"*) ;;
    *) xcrun simctl spawn "$UDID" defaults write "Apple Global Domain" AppleLanguages -array "$KUERZEL"
       xcrun simctl spawn "$UDID" defaults write "Apple Global Domain" AppleLocale -string "$REGION"
       xcrun simctl spawn "$UDID" defaults write "Apple Global Domain" AppleKeyboards -array "$TASTEN" "emoji@sw=Emoji"
       xcrun simctl shutdown "$UDID"; xcrun simctl bootstatus "$UDID" -b | tail -1; echo "neu gestartet mit $KUERZEL" ;;
esac
xcrun simctl status_bar "$UDID" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 --cellularMode active \
    --cellularBars 4 --batteryState discharging --batteryLevel 100
xcrun simctl spawn "$UDID" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true >/dev/null 2>&1
xcrun simctl install "$UDID" "$APP" && echo "App ist drauf"
starten() { xcrun simctl launch --terminate-running-process "$UDID" "$KENNUNG" -sprache "$SPRACHE" "$@" >/dev/null 2>&1 || echo "  startet nicht: $*"; }
foto() { xcrun simctl io "$UDID" screenshot --type=png --mask=ignored "$1" >/dev/null 2>&1 || xcrun simctl io "$UDID" screenshot "$1" >/dev/null 2>&1; }
schritt "Erster Start"
starten -bild alles; sleep 40; foto "$ORDNER/probe.png"; ablegen "Probe"

if [ "$TEIL" = seiten ]; then
    schritt "Aufnehmen"
    N=0
    while read -r NAME ZEILE <&3; do
        [ -n "$NAME" ] || continue
        uhr_stellen
        # shellcheck disable=SC2086
        starten $ZEILE; sleep 11; foto "$ORDNER/$NAME.png"
        uhr_zurueck; N=$((N + 1)); echo "  [$(( $(monoton) - START )) s] $NAME"
        sleep 6; [ $((N % 4)) -eq 0 ] && { ablegen "$N Seiten"; sleep 30; }
    done 3<<LISTE
alles -bild alles
schreiben -bild schreiben
listen -bild listen
kalender -bild kalender
statistik-pflaume -bild statistik -farbe pflaume
eintrag-tanne -bild eintrag -farbe tanne
arbeit -bild arbeit
schlange -bild schlange
widgets -bild widgets
tanne-dunkel -bild alles -farbe tanne -aussehen dunkel
pflaume -bild alles -farbe pflaume
graphit-dunkel -bild alles -farbe graphit -aussehen dunkel
dunkel -bild dunkel
eintrag -bild eintrag
statistik -bild statistik
schlange-marine -bild schlange -farbe hannahmarine
belohnung -bild belohnung
tanne -bild alles -farbe tanne
graphit -bild alles -farbe graphit
pflaume-dunkel -bild alles -farbe pflaume -aussehen dunkel
LISTE
else
    # testWidgets legt Widgets auf den Home-Bildschirm. Auf den Intel-Macs stürzt der dabei ab, dort hilft die Seite „widgets“.
    for TEST in testWidgets testSperrbildschirm; do
        [ -n "$LAUF" ] || break
        schritt "$TEST"
        uhr_stellen
        TEST_RUNNER_SPRACHE="$SPRACHE" TEST_RUNNER_ORDNER="$ORDNER" TEST_RUNNER_KENNUNG="$KENNUNG" \
            xcodebuild test-without-building -xctestrun "$LAUF" -destination "platform=iOS Simulator,id=$UDID" -collect-test-diagnostics never \
            -only-testing:"Bedienung/Aufnahmen/$TEST" >"$TMP/$TEST.log" 2>&1 &
        PID=$!; ( sleep 420; kill "$PID" ) >/dev/null 2>&1 & WACHE=$!
        wait "$PID"; ERGEBNIS=$?; kill "$WACHE" 2>/dev/null
        uhr_zurueck; echo "  Ergebnis: $ERGEBNIS"
        grep -E "BILD|error:|failed|passed" "$TMP/$TEST.log" | cut -c1-700 | head -60
        ablegen "$TEST"; sleep 60
    done
fi
schritt "Fertig"; ls -la "$ORDNER"; ablegen "Fertig"
