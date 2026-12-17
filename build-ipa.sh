#!/usr/bin/env bash
# Build an UNSIGNED HomeCloud .ipa (for Sideloadly / AltStore / ESign / TrollStore).
# Run from the repo root on a Mac with Xcode 26+, Node 20.19+, CocoaPods.
#   ./build-ipa.sh
# Output: ./HomeCloud.ipa
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
export EXPO_PUBLIC_SERVER_URL="${EXPO_PUBLIC_SERVER_URL:-https://homecloudapi.asrient.com}"
export NODE_ENV=production

echo "==> Server: $EXPO_PUBLIC_SERVER_URL"

echo "==> appShared"
cd "$ROOT/appShared"
npm install
npm run tsc

echo "==> mobile deps"
cd "$ROOT/mobile"
npm install

echo "==> expo prebuild (ios)"
npx expo prebuild --platform ios --clean

echo "==> xcodebuild (Release, unsigned)"
cd "$ROOT/mobile/ios"
xcodebuild \
  -workspace HomeCloud.xcworkspace \
  -scheme HomeCloud \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  | (command -v xcpretty >/dev/null && xcpretty || cat)

APP="build/Build/Products/Release-iphoneos/HomeCloud.app"
[ -d "$APP" ] || { echo "HomeCloud.app not found"; exit 1; }

echo "==> package ipa"
rm -rf Payload "$ROOT/HomeCloud.ipa"
mkdir Payload
cp -R "$APP" Payload/
zip -qry "$ROOT/HomeCloud.ipa" Payload
rm -rf Payload

echo "==> Done: $ROOT/HomeCloud.ipa"
