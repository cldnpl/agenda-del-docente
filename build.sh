#!/bin/bash
# Genera il progetto, compila e lancia Agenda del Docente.
#
#   ./build.sh            simulatore
#   ./build.sh --demo     simulatore con dati finti
#   ./build.sh --device   iPhone collegato via cavo
set -euo pipefail

cd "$(dirname "$0")"

SCHEMA="AgendaDocente"
BUNDLE_ID="com.cldnpl.agendadocente"
# DerivedData fuori dalla cartella (il Desktop è sincronizzato su iCloud: la firma fallisce)
DERIVED="${TMPDIR:-/tmp}/AgendaDocente-DerivedData"

DEMO=0
SU_DISPOSITIVO=0
SOLO_TEST=0
for argomento in "$@"; do
  case "$argomento" in
    --demo) DEMO=1 ;;
    --device) SU_DISPOSITIVO=1 ;;
    --test) SOLO_TEST=1 ;;
    *) echo "Argomento sconosciuto: $argomento"; exit 1 ;;
  esac
done

command -v xcodegen >/dev/null || { echo "Manca xcodegen: brew install xcodegen"; exit 1; }
xcodegen generate

if [ "$SU_DISPOSITIVO" = "1" ]; then
  echo "▸ Compilo per iPhone collegato"
  xcodebuild -project "$SCHEMA.xcodeproj" -scheme "$SCHEMA" \
    -destination 'generic/platform=iOS' -derivedDataPath "$DERIVED" \
    -allowProvisioningUpdates build
  echo "▸ Fatto. Apri Xcode e premi Run per installarla sul telefono."
  exit 0
fi

# Simulatore: il primo iPhone disponibile
UDID=$(xcrun simctl list devices available | grep -m1 -oE 'iPhone [^(]*\(([-0-9A-F]{36})\)' | grep -oE '[-0-9A-F]{36}')
[ -n "$UDID" ] || { echo "Nessun simulatore iPhone disponibile"; exit 1; }

if [ "$SOLO_TEST" = "1" ]; then
  echo "▸ Eseguo i test sul simulatore $UDID"
  xcodebuild test -project "$SCHEMA.xcodeproj" -scheme "$SCHEMA" \
    -destination "id=$UDID" -derivedDataPath "$DERIVED"
  exit 0
fi

echo "▸ Compilo per il simulatore $UDID"
xcodebuild -project "$SCHEMA.xcodeproj" -scheme "$SCHEMA" \
  -destination "id=$UDID" -derivedDataPath "$DERIVED" build

xcrun simctl boot "$UDID" 2>/dev/null || true

# Apri la finestra del simulatore. Da Xcode 26 l'app si chiama DeviceHub;
# prima era Simulator.app dentro gli strumenti da sviluppatore.
apri_simulatore() {
  for candidata in \
    "$(xcode-select -p)/Applications/Simulator.app" \
    "/Applications/Xcode.app/Contents/Applications/DeviceHub.app" \
    "/Applications/Xcode.app/Contents/Developer/Applications/Simulator.app"; do
    [ -d "$candidata" ] && { open -a "$candidata" && return 0; }
  done
  echo "  (finestra del simulatore non trovata: l'app è comunque installata e avviata)"
}
apri_simulatore || true

APP="$DERIVED/Build/Products/Debug-iphonesimulator/$SCHEMA.app"
xcrun simctl install "$UDID" "$APP"
xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true

if [ "$DEMO" = "1" ]; then
  xcrun simctl launch "$UDID" "$BUNDLE_ID" -seedDemo
else
  xcrun simctl launch "$UDID" "$BUNDLE_ID"
fi
echo "▸ Avviata."
