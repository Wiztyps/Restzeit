#!/bin/bash
# Aufnahmen für den App Store auf einem Mac bei GitHub. Aufruf: aufnehmen.sh <Zielordner>
# Ergebnis: <Ziel>/de/*.png, <Ziel>/en/*.png und <Ziel>/protokoll.txt
set -uo pipefail
AUS="$1"; mkdir -p "$AUS"
exec > >(tee -a "$AUS/protokoll.txt") 2>&1
HIER="$(cd "$(dirname "$0")" && pwd)"; WURZEL="$(cd "$HIER/../.." && pwd)"; TMP="$(mktemp -d)"
cd "$WURZEL"

monoton() { python3 -c 'import time; print(int(time.monotonic()))'; }
START="$(monoton)"
schritt() { echo; echo "== [$(( $(monoton) - START )) s] $*"; }

# --- Uhr -----------------------------------------------------------------------------------------------------------
# Die Bilder sollen an einem ruhigen Dienstag im Mai um 9:41 Uhr entstehen, nicht nachts an Weihnachten. Die Uhr des
# Rechners geht dafür kurz nach, höchstens ein paar Minuten am Stück, sonst verliert GitHub die Verbindung.
ZIELZEIT="2026-05-19 09:41:20"
VERSTELLT=""
uhr_stellen() {
    ECHT="$(date +%s)"; MONO="$(monoton)"
    sudo systemsetup -setusingnetworktime off >/dev/null 2>&1
    sudo date "$(date -j -f '%Y-%m-%d %H:%M:%S' "$ZIELZEIT" '+%m%d%H%M%Y.%S')" >/dev/null && VERSTELLT=1
    echo "Uhr: $(date)"
}
uhr_zurueck() {
    [ -n "$VERSTELLT" ] || return 0
    local JETZT=$(( ECHT + $(monoton) - MONO ))
    sudo date "$(date -r "$JETZT" '+%m%d%H%M%Y.%S')" >/dev/null; VERSTELLT=""
    sudo systemsetup -setusingnetworktime on >/dev/null 2>&1
    echo "Uhr wieder richtig: $(date)"
}
trap uhr_zurueck EXIT

schritt "Rechner"
sudo systemsetup -settimezone Europe/Berlin >/dev/null 2>&1; echo "Zeitzone: $(date +%Z)"
sw_vers -productVersion; uname -m
XCODE="$(ls -d /Applications/Xcode_2[67]*.app 2>/dev/null | grep -vi beta | sort -V | tail -1)"
[ -n "$XCODE" ] && sudo xcode-select -s "$XCODE"
xcodebuild -version
xcrun simctl list runtimes | grep -i ios

schritt "Simulator"
LAUFZEIT="$(xcrun simctl list runtimes -j | python3 -c 'import json,sys; r=[x for x in json.load(sys.stdin)["runtimes"] if x["isAvailable"] and x["identifier"].split(".")[-1].startswith("iOS")]; r.sort(key=lambda x:[int(n) for n in x["version"].split(".")]); print(r[-1]["identifier"] if r else "")')"
UDID=""
for GERAET in iPhone-18-Pro iPhone-17-Pro iPhone-16-Pro; do
    UDID="$(xcrun simctl create "Store" "com.apple.CoreSimulator.SimDeviceType.$GERAET" "$LAUFZEIT" 2>/dev/null)" && [ -n "$UDID" ] && break
    UDID=""
done
echo "$GERAET $LAUFZEIT $UDID"
[ -n "$UDID" ] || exit 1

schritt "App bauen"
xcodebuild build -project Restzeit.xcodeproj -scheme Restzeit -configuration Debug -destination "platform=iOS Simulator,id=$UDID" \
    -derivedDataPath "$TMP/app" >"$TMP/app.log" 2>&1 || { grep -E "error:" "$TMP/app.log" | sort -u | head -30; tail -20 "$TMP/app.log"; exit 1; }
APP="$TMP/app/Build/Products/Debug-iphonesimulator/Restzeit.app"
KENNUNG="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist")"
echo "$KENNUNG"; codesign -d --entitlements - "$APP" 2>/dev/null | grep -a -o "group[.a-z]*" | head -2

schritt "Bedienung bauen (Widgets, Sperrbildschirm)"
( cd "$HIER/bedienung" && { command -v xcodegen >/dev/null || brew install --quiet xcodegen >"$TMP/brew.log" 2>&1; } && xcodegen generate --quiet ) || tail -5 "$TMP/brew.log"
xcodebuild build-for-testing -project "$HIER/bedienung/Bedienung.xcodeproj" -scheme Bedienung -destination "platform=iOS Simulator,id=$UDID" \
    -derivedDataPath "$TMP/ui" >"$TMP/ui.log" 2>&1 || { grep -E "error:" "$TMP/ui.log" | sort -u | head; }
LAUF="$(ls "$TMP"/ui/Build/Products/*.xctestrun 2>/dev/null | head -1)"; echo "${LAUF:-keine Bedienung}"

sprache_setzen() { # Kürzel mit Region, Region
    local ORDNER="$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Library/Preferences"; mkdir -p "$ORDNER"
    cat >"$ORDNER/.GlobalPreferences.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>AppleLanguages</key><array><string>$1</string></array><key>AppleLocale</key><string>$2</string></dict></plist>
PLIST
    cat >"$ORDNER/com.apple.keyboard.ContinuousPath.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>KeyboardContinuousPathEnabled</key><false/></dict></plist>
PLIST
}
# Zwischenstände gleich hochladen, falls der Rechner die Zeit überschreitet.
ablegen() {
    [ -n "${ABLAGE:-}" ] || return 0
    ( cd "$AUS" && { [ -d .git ] || { git init -q -b "$ZWEIG"; git config user.name Claude; git config user.email noreply@anthropic.com; }; } \
        && git add -A && git commit -q -m "$1" && git push -q --force "$ABLAGE" "HEAD:refs/heads/$ZWEIG" ) >/dev/null 2>&1 && echo "abgelegt: $1"
}
foto() { xcrun simctl io "$UDID" screenshot --type=png --mask=ignored "$1" >/dev/null 2>&1 || xcrun simctl io "$UDID" screenshot "$1" >/dev/null 2>&1; }

aufnehmen() { # de|en, de-DE, de_DE
    local ORDNER="$AUS/$1" ZEILE NAME; mkdir -p "$ORDNER"
    schritt "Simulator starten: $1"
    xcrun simctl shutdown "$UDID" >/dev/null 2>&1; sprache_setzen "$2" "$3"
    xcrun simctl bootstatus "$UDID" -b >/dev/null 2>&1
    xcrun simctl status_bar "$UDID" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 --cellularMode active \
        --cellularBars 4 --batteryState charged --batteryLevel 100 >/dev/null 2>&1
    xcrun simctl spawn "$UDID" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true >/dev/null 2>&1
    xcrun simctl install "$UDID" "$APP"
    xcrun simctl launch --terminate-running-process "$UDID" "$KENNUNG" -bild alles -sprache "$1" >/dev/null 2>&1; sleep 20

    schritt "Aufnehmen: $1"
    uhr_stellen
    while read -r NAME ZEILE; do
        [ -n "$NAME" ] || continue
        # shellcheck disable=SC2086
        xcrun simctl launch --terminate-running-process "$UDID" "$KENNUNG" -sprache "$1" $ZEILE >/dev/null 2>&1 || echo "  startet nicht: $NAME"
        sleep 6; foto "$ORDNER/$NAME.png"; echo "  $NAME"
    done <<LISTE
alles -bild alles
schreiben -bild schreiben
listen -bild listen
kalender -bild kalender
statistik -bild statistik
eintrag -bild eintrag
dunkel -bild dunkel
arbeit -bild arbeit
tanne -bild alles -farbe tanne
tanne-dunkel -bild alles -farbe tanne -aussehen dunkel
pflaume -bild alles -farbe pflaume
pflaume-dunkel -bild alles -farbe pflaume -aussehen dunkel
graphit -bild alles -farbe graphit
graphit-dunkel -bild alles -farbe graphit -aussehen dunkel
statistik-pflaume -bild statistik -farbe pflaume
kalender-tanne-dunkel -bild kalender -farbe tanne -aussehen dunkel
schlange -bild schlange
schlange-marine -bild schlange -farbe hannahmarine
belohnung -bild belohnung
eintrag-tanne -bild eintrag -farbe tanne
listen-tanne -bild listen -farbe tanne
LISTE
    uhr_zurueck
    ablegen "$1: Seiten der App"

    [ -n "$LAUF" ] || return 0
    for TEST in testWidgets testSperrbildschirm; do
        schritt "$TEST: $1"
        uhr_stellen
        TEST_RUNNER_SPRACHE="$1" TEST_RUNNER_ORDNER="$ORDNER" TEST_RUNNER_KENNUNG="$KENNUNG" \
            xcodebuild test-without-building -xctestrun "$LAUF" -destination "platform=iOS Simulator,id=$UDID" \
            -only-testing:"Bedienung/Aufnahmen/$TEST" >"$TMP/$TEST.log" 2>&1 &
        local PID=$!; ( sleep 330; kill "$PID" 2>/dev/null ) & local WACHE=$!
        wait "$PID"; echo "  Ergebnis: $?"; kill "$WACHE" 2>/dev/null
        uhr_zurueck
        grep -E "BILD|error:|failed" "$TMP/$TEST.log" | cut -c1-300 | head -40
        ablegen "$1: $TEST"
    done
}

aufnehmen en en-US en_US
aufnehmen de de-DE de_DE
xcrun simctl shutdown "$UDID" >/dev/null 2>&1
schritt "Fertig"; ls -la "$AUS"/de "$AUS"/en
