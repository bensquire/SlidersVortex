#!/bin/bash
# Build SlidersVortex.saver.
#
# Env overrides (used by CI):
#   VERSION            marketing version written into Info.plist
#                      (default: whatever Resources/Info.plist already says)
#   CODESIGN_IDENTITY  signing identity (default "-", ad-hoc self-signing)
set -euo pipefail

cd "$(dirname "$0")"

NAME="SlidersVortex"
SAVER="$NAME.saver"
BUILD="build"
# Kept in sync with LSMinimumSystemVersion in Resources/Info.plist by a test.
DEPLOYMENT_TARGET=11.0

VERSION="${VERSION:-}"
IDENTITY="${CODESIGN_IDENTITY:--}"

rm -rf "$BUILD" "$SAVER"
mkdir -p "$BUILD/$SAVER/Contents/MacOS" "$BUILD/$SAVER/Contents/Resources"

PLIST="$BUILD/$SAVER/Contents/Info.plist"
cp Resources/Info.plist "$PLIST"
cp Resources/vortex.html "$BUILD/$SAVER/Contents/Resources/"

if [[ -n "$VERSION" ]]; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$PLIST"
    /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $VERSION" "$PLIST"
fi

# Universal binary: a .saver is loaded into the host's screensaver process, so
# the bundle needs a slice matching the Mac running it, not the one building it.
for arch in arm64 x86_64; do
    swiftc Sources/VortexView.swift \
        -module-name "$NAME" \
        -target "$arch-apple-macos$DEPLOYMENT_TARGET" \
        -framework ScreenSaver -framework WebKit -framework AppKit \
        -emit-library -Xlinker -bundle \
        -O \
        -o "$BUILD/$NAME-$arch"
done
lipo -create -output "$BUILD/$SAVER/Contents/MacOS/$NAME" \
    "$BUILD/$NAME-arm64" "$BUILD/$NAME-x86_64"

mv "$BUILD/$SAVER" "$SAVER"
rm -rf "$BUILD"

# Sign so AMFI lets the bundle load on Sonoma+. Ad-hoc ("-") by default;
# a real Developer ID additionally gets a hardened runtime and a timestamp,
# neither of which ad-hoc signing can carry.
SIGN_FLAGS=(--force --sign "$IDENTITY")
[[ "$IDENTITY" != "-" ]] && SIGN_FLAGS+=(--options runtime --timestamp)
codesign "${SIGN_FLAGS[@]}" "$SAVER/Contents/MacOS/$NAME"
codesign "${SIGN_FLAGS[@]}" "$SAVER"

echo "Built $SAVER ($(lipo -archs "$SAVER/Contents/MacOS/$NAME"))${VERSION:+ v$VERSION}"
echo "Install: double-click $SAVER, or: cp -r $SAVER ~/Library/Screen\\ Savers/"
