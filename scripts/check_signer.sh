#!/bin/sh
# usage: check_signer.sh <apk> <package-id>; exit 0 only if the APK's signer is in registered-keys/<package>.txt
set -eu
apk="$1"; pkg="$2"; list="$(dirname "$0")/../registered-keys/$pkg.txt"
[ -f "$list" ] || { echo "no registered-keys/$pkg.txt: package not registered here"; exit 1; }
fp=$(keytool -printcert -jarfile "$apk" | sed -n 's/^ *SHA256: *//p' | head -1 | tr 'a-f' 'A-F')
[ -n "$fp" ] || { echo "APK has no v1 signature block readable by keytool; check with apksigner"; exit 1; }
grep -qix "$fp" "$list" && echo "signer ok: $fp" || { echo "signer $fp not registered for $pkg"; exit 1; }
