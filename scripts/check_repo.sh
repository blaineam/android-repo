#!/bin/sh
# usage: check_repo.sh <repo dir>; exit 0 only if every APK in it is signed by a key registered for its package.
# Runs right before the index is signed, over the APKs that were already published as well as the new one.
# The package id is read from the APK itself, not from its file name. Files that are neither an APK nor part of
# the index are removed from <repo dir>, so they can't be indexed.
set -eu
dir="$1"; here="$(dirname "$0")"
A2=$(ls -d "${ANDROID_HOME:-/nonexistent}"/build-tools/*/aapt2 "${AAPT2:-/nonexistent}" 2>/dev/null | sort -V | tail -1)
[ -n "$A2" ] || { echo "aapt2 not found (set AAPT2)"; exit 1; }
bad=0
for f in "$dir"/* "$dir"/.[!.]*; do
  [ -e "$f" ] || [ -L "$f" ] || continue
  name="${f##*/}"
  case "$name" in
    *.apk)
      pkg=$("$A2" dump packagename "$f" 2>/dev/null | tr -d '\r') || pkg=""
      case "$pkg" in
        ""|*[!A-Za-z0-9_.]*) echo "$name: no readable package id"; bad=1; continue ;;
      esac
      "$here/check_signer.sh" "$f" "$pkg" || { echo "$name: not accepted as $pkg"; bad=1; } ;;
    entry.jar|entry.json|entry.json.asc|index-v1.jar|index-v1.json|index-v1.json.asc|index-v2.json|index.jar|index.xml) ;;
    *) echo "$name: not part of the catalogue, left out"; rm -rf -- "$f" ;;
  esac
done
[ "$bad" = 0 ] || { echo "Nothing was signed. Remove or replace the files named above in the release first."; exit 1; }
