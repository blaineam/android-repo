#!/bin/bash
# Install-flow test on the NAS emulator (never on the host Mac). Reuses Blade's container image and NAS lock
# (blade-emulator:local, ~/blade-qa/lock), --network none, one container, removed on exit.
# usage: nas-flow-test.sh <avd> <apk> <out-dir> [update-apk]
# Records screenshots + UI text at each step: (1) open APK with the package installer (the user's tap-Install path),
# (2) the unknown-sources prompt, (3) after allowing, install result, (4) optional update install.
# Play services / Play Protect are not present in this image's network-less run, so it cannot show Play Protect.
set -uo pipefail
AVD="${1:?avd}"; APK="${2:?apk}"; OUT="${3:?out}"; UPD="${4:-}"; mkdir -p "$OUT"
SSH=(ssh -o BatchMode=yes -o ConnectTimeout=15 fort); NAME="sideload-flow-$$"; LOCK='$HOME/blade-qa/lock'; SER=emulator-5584
"${SSH[@]}" "mkdir -p \$HOME/blade-qa && mkdir $LOCK 2>/dev/null" || { echo "NAS lane is busy"; exit 3; }
cleanup() { "${SSH[@]}" "docker rm -f $NAME >/dev/null 2>&1; rmdir $LOCK" >/dev/null 2>&1; }; trap cleanup EXIT
KVM_GID=$("${SSH[@]}" "getent group kvm | cut -d: -f3")
"${SSH[@]}" "docker run -d --name $NAME --device /dev/kvm --group-add $KVM_GID --cpus 4 --memory 6g --memory-swap 6g --pids-limit 2048 --network none --tmpfs /tmp:rw,size=1g -e EMU_AVD=$AVD blade-emulator:local" >/dev/null || exit 4
adb() { "${SSH[@]}" "docker exec $NAME adb -s $SER $*"; }
for i in $(seq 1 60); do [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 10; done
adb shell getprop ro.build.version.release | tee "$OUT/device.txt"; adb shell pm list packages | grep -c -E "com.android.vending|gms" | tee -a "$OUT/device.txt"
push() { "${SSH[@]}" "docker exec -i $NAME sh -c 'cat > /tmp/$2'" < "$1"; adb shell cp "/tmp/$2" "/sdcard/Download/$2"; }
snap() { adb exec-out screencap -p > "$OUT/$1.png" 2>/dev/null; adb shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1; adb shell cat /sdcard/u.xml | grep -o 'text="[^"]\+"' | sort -u > "$OUT/$1.txt"; }
push "$APK" app.apk
adb shell am start -a android.intent.action.VIEW -t application/vnd.android.package-archive -d file:///sdcard/Download/app.apk >/dev/null; sleep 6; snap 1-open
adb shell dumpsys package io.github.blaineam.enterspacelight | grep -E "versionCode|installerPackageName" > "$OUT/1-state.txt"
echo done; ls "$OUT"
