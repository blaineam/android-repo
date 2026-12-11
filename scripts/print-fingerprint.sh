#!/bin/sh
# Print the SHA-256 signing fingerprint of a keystore or APK so it can be compared with the
# Play Console "Android developer verification" key list. Prints ONLY the fingerprint.
# keystore: keytool prompts for the password itself (never pass it on the command line).
#   ./print-fingerprint.sh store  /path/to/release.jks [alias]
#   ./print-fingerprint.sh apk    /path/to/app.apk
case "$1" in
  store) keytool -list -v -keystore "$2" ${3:+-alias "$3"} | grep 'SHA256:' ;;
  apk)   keytool -printcert -jarfile "$2" | grep 'SHA256:' ;;
  *) echo "usage: $0 store|apk <path> [alias]"; exit 2 ;;
esac
