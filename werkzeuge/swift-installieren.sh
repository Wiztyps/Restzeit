#!/bin/bash
# Installiert Swift 6.0.3 nach /opt/swift6, ohne etwas am System zu ändern. Gebraucht für die Tests der Kernlogik und
# die Typprüfung unter Linux. Getestet auf Ubuntu 24.04 (x86-64). Lädt rund 500 MB, belegt danach 2,2 GB.
#
# swift.org ist in Claudes Arbeitsumgebung oft gesperrt, archive.ubuntu.com nicht. Deshalb kommen die Pakete von dort.
# Eine Meldung von tar zu „sitecustomize.py“ ist harmlos.
set -euo pipefail
ZIEL="${1:-/opt/swift6}"
if [ -x "$ZIEL/usr/libexec/swift/bin/swiftc" ]; then echo "Swift liegt schon in $ZIEL"; exit 0; fi
LADEN="$(mktemp -d)"; trap 'rm -rf "$LADEN"' EXIT
mkdir -p "$ZIEL"
while read -r summe pfad; do
  datei="$LADEN/$(basename "$pfad")"
  curl -fsSL --retry 2 "http://archive.ubuntu.com/ubuntu/pool/$pfad" -o "$datei" \
    || curl -fsSL --retry 2 "http://old-releases.ubuntu.com/ubuntu/pool/$pfad" -o "$datei"
  echo "$summe  $datei" | sha256sum -c --quiet -
  dpkg-deb -x "$datei" "$ZIEL"
  echo "ok $(basename "$pfad")"
done <<'LISTE'
b233b51932e8bda24e4d17c9cc5585b2309ef062278ffc56caae1f76f1225233 universe/s/swiftlang/swiftlang_6.0.3-2build1_amd64.deb
215d409dd0852b6dda1a0391aeb229130107c3ac2dfd133ce28dd823308bb76f universe/s/swiftlang/libswiftlang_6.0.3-2build1_amd64.deb
314c7111ddde55994088d1084534740081c911c86c2db1414a48f5bacd3a4d56 main/i/icu/libicu76_76.1-4ubuntu2_amd64.deb
89816afcd0d557305a9e126ed63a104bbfd6afc80a426c87fbad89445973e266 main/libx/libxml2/libxml2-16_2.14.5+dfsg-0.2_amd64.deb
8e8ed37b8082c7fe08b75f609a23b114860e3d1a87256e7e3b8f66167e659d33 main/p/python3.13/libpython3.13_3.13.7-1_amd64.deb
28e4ec81135f7e6125ee1bde4b4635988a4963bdd94a59405337249d1d4fc0cd main/p/python3.13/libpython3.13-minimal_3.13.7-1_amd64.deb
41917dfe8eda4678309800daf70848b6b04e7a87b0bbf34b4ffdbffd3e503a24 main/p/python3.13/libpython3.13-stdlib_3.13.7-1_amd64.deb
baa49afb55be59d64ef1b9d12d1640001d3d69cd223d81f0cec7fc8d9d6b605b main/libe/libedit/libedit2_3.1-20250104-1build1_amd64.deb
b0cf00fca9a1fd4220535c36b936a2dea4d9b66dabee630b39c5c0098d7b7d67 main/libb/libbsd/libbsd0_0.12.2-2build1_amd64.deb
ff989178c3dc95a434238bd6dfc903ba57962d7571cfd72ebea00396c6ed202d main/libm/libmd/libmd0_1.1.0-2build3_amd64.deb
LISTE
cat > "$ZIEL/env.sh" <<UMGEBUNG
export PATH=$ZIEL/usr/libexec/swift/bin:\$PATH
export LD_LIBRARY_PATH=$ZIEL/usr/lib/x86_64-linux-gnu:$ZIEL/usr/libexec/swift/lib:$ZIEL/usr/libexec/swift/lib/swift/linux:$ZIEL/usr/lib/swift/linux\${LD_LIBRARY_PATH:+:\$LD_LIBRARY_PATH}
UMGEBUNG
( . "$ZIEL/env.sh"; swiftc --version )
