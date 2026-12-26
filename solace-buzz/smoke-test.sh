#!/usr/bin/env bash
# Usage: smoke-test.sh <app.apk> <screenshot.png>
# Opens the app on the connected phone or emulator. Fails unless its first screen appears and nothing crashes.
set -euo pipefail
apk="$1"
screenshot="$2"
package=xyz.goodjob.solacebuzz

fail() {
  echo "$1" >&2
  adb logcat -d -t 200 >&2
  exit 1
}

screen() {
  adb shell 'uiautomator dump /data/local/tmp/screen.xml >/dev/null 2>&1; cat /data/local/tmp/screen.xml 2>/dev/null'
}

crashed() {
  [[ "$(adb logcat -d -b crash)" == *"$package"* ]]
}

adb install -r "$apk"
adb logcat -b all -c
adb shell rm -f /data/local/tmp/screen.xml
trap 'adb exec-out screencap -p >"$screenshot"' EXIT
# Without --pct-syskeys, monkey gives up on a phone that has no physical keys.
adb shell monkey -p "$package" -c android.intent.category.LAUNCHER --pct-syskeys 0 1 >/dev/null || fail "The app does not start."

# Flutter draws the screen itself and describes it only to those who ask, as uiautomator does. A button that has a name proves
# that the app's own code has run. What it says is up to the author.
button="package=\"$package\" content-desc=\"[^\"]+\" checkable=\"[a-z]+\" checked=\"[a-z]+\" clickable=\"true\""
deadline=$((SECONDS + 120))
until [[ "$(screen)" =~ $button ]]; do
  if crashed; then fail "The app has crashed."; fi
  [ "$SECONDS" -lt "$deadline" ] || fail "The first screen has not appeared."
  sleep 1
done
if crashed; then fail "The app has crashed."; fi
adb shell pidof "$package" >/dev/null || fail "The app has closed itself."
echo "The app has opened."
