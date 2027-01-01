#!/bin/bash
# Tests check_repo.sh with stand-ins for aapt2 and apksigner: the "APKs" are text files with a package id on the
# first line and a signing fingerprint on the second. Needs nothing from Android. usage: scripts/test_check_repo.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"; tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT; fails=0
unset ANDROID_HOME; export AAPT2="$tmp/aapt2" APKSIGNER="$tmp/apksigner"
printf '#!/bin/sh\nsed -n 1p "$3"\n' > "$AAPT2"
printf '#!/bin/sh\necho "Signer #1 certificate SHA-256 digest: $(sed -n 2p "$3")"\n' > "$APKSIGNER"
chmod +x "$AAPT2" "$APKSIGNER"
pkg=com.blaineam.shoutfetti
key=$(head -1 "$here/../registered-keys/$pkg.txt" | tr -d ':' | tr A-F a-f); other=$(printf '%064d' 1)

new() { rm -rf "$tmp/repo"; mkdir "$tmp/repo"; }
apk() { printf '%s\n%s\n' "$2" "$3" > "$tmp/repo/$1"; }
expect() { # <ok|refused> <what>
  if out=$("$here/check_repo.sh" "$tmp/repo" 2>&1); then got=ok; else got=refused; fi
  [ "$got" = "$1" ] && echo "pass: $2" || { echo "FAIL: $2 (got $got)"; echo "$out"; fails=1; }
}
new; expect ok "an empty catalogue"
new; apk "${pkg}_1.apk" $pkg "$key"; apk "${pkg}_2.apk" $pkg "$key"; touch "$tmp/repo/index-v2.json" "$tmp/repo/entry.jar"
expect ok "registered keys only"
[ -e "$tmp/repo/index-v2.json" ] && [ -e "$tmp/repo/entry.jar" ] || { echo "FAIL: index files were removed"; fails=1; }
apk "${pkg}_0.apk" $pkg "$other"; expect refused "one older APK with another key"
new; apk "${pkg}_1.apk" com.example.other "$key"; expect refused "a package that is not registered, whatever the file is called"
new; apk "${pkg}_1.apk" "" "$key"; expect refused "an APK without a package id"
new; apk "${pkg}_1.apk" "../$pkg" "$key"; expect refused "a package id with other characters"
new; apk "${pkg}_1.apk" $pkg ""; expect refused "an APK whose signature does not verify"
new; apk "a b.apk" $pkg "$key"; touch "$tmp/repo/other.zip" "$tmp/repo/.hidden"; expect ok "other files don't stop it"
[ "$(ls -A "$tmp/repo")" = "a b.apk" ] || { echo "FAIL: other files stayed"; fails=1; }
new; apk "${pkg}_1.apk" $pkg "$key"; AAPT2=/nonexistent expect refused "no aapt2"
exit $fails
