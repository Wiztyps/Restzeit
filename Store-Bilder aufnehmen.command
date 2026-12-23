#!/bin/bash
# Nimmt die Bilder für den App Store auf, deutsch und englisch, mit Beispieldaten.
#
# Start: Doppelklick im Finder. Es dauert etwa 10 Minuten, der Mac lässt sich dabei weiter benutzen.
# Ergebnis: ein Ordner „Taskpilot Store-Bilder …“ auf dem Schreibtisch.
#
# Die App läuft dafür in einem eigenen Simulator, der am Ende wieder verschwindet. Andere Simulatoren, das iPhone und die
# echten Einträge bleiben unberührt. Welche Seiten es gibt, steht in App/Services/ScreenshotMode.swift.

cd "$(dirname "$0")" || exit 1

SEITEN="alles schreiben listen kalender statistik eintrag dunkel arbeit"
# Apple verlangt derzeit nur diese Größe (1206 x 2622 oder 1179 x 2556) und rechnet sie für andere iPhones um.
GERAETE="iPhone-17-Pro iPhone-16-Pro iPhone-18-Pro iPhone-17 iPhone-15-Pro iPhone-16 iPhone-15"

TMP="$(mktemp -d "${TMPDIR:-/tmp}/store-bilder.XXXXXX")" || exit 1
ZIEL="$HOME/Desktop/Taskpilot Store-Bilder $(date '+%Y-%m-%d %H.%M')"
UDID=""

aufraeumen() {
    [ -n "$UDID" ] && { xcrun simctl shutdown "$UDID"; xcrun simctl delete "$UDID"; } >/dev/null 2>&1
    rm -rf "$TMP"
    # Nur, wenn er leer geblieben ist.
    rmdir "$ZIEL" 2>/dev/null
}
trap aufraeumen EXIT
trap 'exit 1' INT TERM

fehler() {
    echo
    echo "Das hat nicht geklappt: $1"
    [ -n "$2" ] && [ -f "$2" ] && { echo; grep -E "error:|fehlgeschlagen|FAILED" "$2" | head -20; echo; tail -15 "$2"; }
    echo
    echo "Bitte den Text in diesem Fenster kopieren und Claude schicken."
    exit 1
}

schritt() { echo; echo "== $1"; }

# Xcode finden, auch wenn das Terminal nur die kleinen Entwicklerwerkzeuge kennt.
if ! xcodebuild -version >/dev/null 2>&1; then
    XCODE="$(mdfind "kMDItemCFBundleIdentifier == 'com.apple.dt.Xcode'" 2>/dev/null | head -1)"
    [ -d "$XCODE/Contents/Developer" ] && export DEVELOPER_DIR="$XCODE/Contents/Developer"
fi
xcodebuild -version || fehler "Xcode wurde nicht gefunden."

# Der Mac soll währenddessen nicht einschlafen.
caffeinate -i -w $$ >/dev/null 2>&1 &

# Gleich zu Beginn, damit die Frage nach dem Zugriff nicht erst nach dem Bauen kommt.
mkdir -p "$ZIEL" || fehler "Auf dem Schreibtisch lässt sich kein Ordner anlegen. Fragt der Mac nach Zugriff für das Terminal: erlauben."

schritt "Simulator anlegen"
for GERAET in $GERAETE; do
    UDID="$(xcrun simctl create "Taskpilot Store-Bilder" "com.apple.CoreSimulator.SimDeviceType.$GERAET" 2>/dev/null)" && [ -n "$UDID" ] && break
    UDID=""
done
[ -n "$UDID" ] || fehler "Es fehlt ein iPhone-Simulator. In Xcode unter Settings, Components die Plattform iOS laden und noch einmal starten."
echo "$GERAET"

schritt "App bauen (dauert am längsten)"
xcodebuild build -project Restzeit.xcodeproj -scheme Restzeit -configuration Debug \
    -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$TMP/build" >"$TMP/bauen.log" 2>&1 \
    || fehler "Die App ließ sich nicht bauen." "$TMP/bauen.log"
APP="$TMP/build/Build/Products/Debug-iphonesimulator/Restzeit.app"
KENNUNG="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist" 2>/dev/null)"
[ -n "$KENNUNG" ] || fehler "Die gebaute App wurde nicht gefunden." "$TMP/bauen.log"
echo "$KENNUNG"

# Sprache des Simulators, solange er aus ist. Gilt auch für Tastatur und Systemtexte.
sprache_setzen() {
    local ORDNER="$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Library/Preferences"
    mkdir -p "$ORDNER"
    cat >"$ORDNER/.GlobalPreferences.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>AppleLanguages</key><array><string>$1</string></array>
<key>AppleLocale</key><string>$2</string>
</dict></plist>
PLIST
    # Sonst liegt beim ersten Mal ein Hinweis zum Wischen über der Tastatur.
    cat >"$ORDNER/com.apple.keyboard.ContinuousPath.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>KeyboardContinuousPathEnabled</key><false/></dict></plist>
PLIST
}

ANZAHL=0
aufnehmen() { # Ordner, Kürzel, Sprache, Region
    local ORDNER="$ZIEL/$1" NUMMER=0 SEITE
    schritt "Bilder: $1"
    mkdir -p "$ORDNER" || fehler "Auf dem Schreibtisch lässt sich kein Ordner anlegen."
    xcrun simctl shutdown "$UDID" >/dev/null 2>&1
    sprache_setzen "$3" "$4"
    xcrun simctl bootstatus "$UDID" -b >"$TMP/start.log" 2>&1 || fehler "Der Simulator startet nicht." "$TMP/start.log"
    xcrun simctl status_bar "$UDID" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 \
        --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100 >/dev/null 2>&1
    xcrun simctl spawn "$UDID" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true >/dev/null 2>&1
    xcrun simctl install "$UDID" "$APP" >"$TMP/install.log" 2>&1 || fehler "Die App ließ sich nicht installieren." "$TMP/install.log"
    # Einmal vorab öffnen: Der erste Start dauert länger.
    xcrun simctl launch --terminate-running-process "$UDID" "$KENNUNG" -bild alles -sprache "$2" >/dev/null 2>&1
    sleep 12
    for SEITE in $SEITEN; do
        NUMMER=$((NUMMER + 1))
        xcrun simctl launch --terminate-running-process "$UDID" "$KENNUNG" -bild "$SEITE" -sprache "$2" >"$TMP/launch.log" 2>&1 \
            || fehler "Die App startet nicht." "$TMP/launch.log"
        sleep 7
        xcrun simctl io "$UDID" screenshot --type=png --mask=ignored "$TMP/bild.png" >"$TMP/foto.log" 2>&1 \
            || xcrun simctl io "$UDID" screenshot "$TMP/bild.png" >"$TMP/foto.log" 2>&1 \
            || fehler "Das Bild ließ sich nicht aufnehmen." "$TMP/foto.log"
        # App Store Connect nimmt keine Bilder mit Transparenz an, deshalb JPEG.
        sips -s format jpeg -s formatOptions best "$TMP/bild.png" --out "$ORDNER/$NUMMER $SEITE.jpg" >/dev/null 2>&1 \
            || fehler "Das Bild ließ sich nicht umwandeln."
        ANZAHL=$((ANZAHL + 1))
        echo "  $NUMMER $SEITE"
    done
}

aufnehmen "Deutsch" de de-DE de_DE
aufnehmen "Englisch" en en-US en_US

GROESSE="$(sips -g pixelWidth -g pixelHeight "$ZIEL/Deutsch/1 alles.jpg" 2>/dev/null | awk '/pixel/ {print $2}' | paste -s -d x -)"
schritt "Fertig: $ANZAHL Bilder, $GROESSE Pixel"
echo "$ZIEL"
open "$ZIEL"
