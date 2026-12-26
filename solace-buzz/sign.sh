#!/bin/sh
# Usage: sign.sh <unsigned.apk> <signed.apk> <version>
# Signs a release build of Solace Buzz with the key that phones know, and nothing else.
# Needs KEYSTORE (a file) and KEYSTORE_PASSWORD. Gradle never sees them, because it runs plugins and libraries of many authors.
set -eu
unsigned="$1"
signed="$2"
version="$3"
package=xyz.goodjob.solacebuzz
# Phones that have the app accept no other certificate, and Google has it registered for this package.
certificate=e58eacb5d9d1106293f258cf8187bbe779ab1ca31770d1d3c06404b28a8ad41c

tools="$(find "${ANDROID_HOME:?}/build-tools" -mindepth 1 -maxdepth 1 | sort -V | tail -n 1)"

described="$("$tools/aapt2" dump badging "$unsigned")"
case "$described" in
  "package: name='$package' versionCode='${version##*.}' versionName='$version' "*) ;;
  *)
    echo "This is not $package $version:" >&2
    echo "$described" | head -n 1 >&2
    exit 1
    ;;
esac
if echo "$described" | grep -q '^application-debuggable'; then
  echo "This is a debug build." >&2
  exit 1
fi

"$tools/apksigner" sign --ks "${KEYSTORE:?}" --ks-key-alias solacebuzz --ks-pass env:KEYSTORE_PASSWORD \
  --v4-signing-enabled false --out "$signed" "$unsigned"
"$tools/apksigner" verify --print-certs "$signed" | grep -q "certificate SHA-256 digest: $certificate\$" || {
  rm -f "$signed"
  echo "This is not the key that phones know." >&2
  exit 1
}
