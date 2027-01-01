#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname "$0")" && pwd)"
VENDOR="$ROOT/Vendor"
URL="https://assets.pingone.com/pingonemobile/ios-sdk/release/PingOneSDK.xcframework.2.4.2.zip"
CHECKSUM="7b2babf3e42d4fc5b999cc56c4e0fc487cea687cde1bc0c2dd588f2487064835"
ZIP="$VENDOR/PingOneSDK.xcframework.2.4.2.zip"

mkdir -p "$VENDOR"
curl -L --fail --output "$ZIP" "$URL"

ACTUAL="$(shasum -a 256 "$ZIP" | awk '{print $1}')"
if [ "$ACTUAL" != "$CHECKSUM" ]; then
  echo "PingOne SDK checksum mismatch." >&2
  echo "expected $CHECKSUM" >&2
  echo "actual   $ACTUAL" >&2
  exit 1
fi

rm -rf "$VENDOR/PingOneSDK.xcframework"
unzip -q "$ZIP" -d "$VENDOR"
rm -f "$ZIP"

if [ ! -d "$VENDOR/PingOneSDK.xcframework" ]; then
  echo "PingOneSDK.xcframework was not found after unzip." >&2
  exit 1
fi

echo "Installed official PingOneSDK 2.4.2 into $VENDOR/PingOneSDK.xcframework"
