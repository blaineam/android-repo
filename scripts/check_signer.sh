#!/bin/sh
# usage: check_signer.sh <apk> <package-id>; exit 0 only if the APK's signer is in registered-keys/<package>.txt
# Uses apksigner (handles v2/v3-only signatures); CI runners have it in $ANDROID_HOME/build-tools.
set -eu
apk="$1"; pkg="$2"; list="$(dirname "$0")/../registered-keys/$pkg.txt"
[ -f "$list" ] || { echo "no registered-keys/$pkg.txt: package not registered here"; exit 1; }
AS=$(ls -d "${ANDROID_HOME:-/nonexistent}"/build-tools/*/apksigner "${APKSIGNER:-/nonexistent}" 2>/dev/null | sort -V | tail -1)
[ -n "$AS" ] || { echo "apksigner not found (set APKSIGNER)"; exit 1; }
out=$("$AS" verify --print-certs "$apk" 2>&1 || true)
fp=$(printf "%s\n" "$out" | sed -n 's/^Signer #1 certificate SHA-256 digest: *//p' | head -1 | tr a-f A-F | sed 's/../&:/g; s/:$//')
[ -n "$fp" ] || { echo "APK signature did not verify ($AS):"; printf "%s\n" "$out" | grep -v "^WARNING" | head -8; exit 1; }
grep -qix "$fp" "$list" && echo "signer ok: $fp" || { echo "signer $fp not registered for $pkg"; exit 1; }
