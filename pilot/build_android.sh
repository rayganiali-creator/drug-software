#!/bin/bash
# Run on your own trusted Flutter workstation, never on the public VM.
set -euo pipefail
umask 077
cd "$(dirname "$0")/../mobile"
host=${1:-}
[[ "$host" =~ ^[A-Za-z0-9.-]+\.[A-Za-z]{2,}$ ]] || { echo "Usage: bash pilot/build_android.sh api.your-domain.tld"; exit 2; }
keys="$HOME/.medsmarter-pilot"
mkdir -p "$keys"
chmod 700 "$keys"
export MED_SIGNING_PROPERTIES="$keys/signing.properties"
if [[ ! -f "$MED_SIGNING_PROPERTIES" ]]; then
    [[ ! -e "$keys/pilot.p12" ]] || { echo "Restore the matching signing.properties backup."; exit 1; }
    export PILOT_STORE_PASSWORD="$(openssl rand -hex 32)"
    keytool -genkeypair -alias pilot -keyalg RSA -keysize 3072 -validity 10000 -dname "CN=MedSmarter Pilot" \
        -storetype PKCS12 -keystore "$keys/pilot.p12" -storepass:env PILOT_STORE_PASSWORD
    printf 'storeFile=%s/pilot.p12\nkeyAlias=pilot\nstorePassword=%s\nkeyPassword=%s\n' \
        "$keys" "$PILOT_STORE_PASSWORD" "$PILOT_STORE_PASSWORD" > "$MED_SIGNING_PROPERTIES"
    unset PILOT_STORE_PASSWORD
    echo "Keep an encrypted private backup of $keys. Never share these files."
fi
flutter pub get
flutter build apk --release --dart-define="PILOT_ORIGIN=https://$host"
echo "Output: $PWD/build/app/outputs/flutter-apk/app-release.apk"
