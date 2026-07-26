#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

SAVER="SlidersVortex.saver"
DEST="$HOME/Library/Screen Savers/$SAVER"

./build.sh

# Kill every process that might have the old bundle mmap'd.
# If any of these are still alive, the kernel holds the old signed pages and
# rejects the new binary with "Invalid Page" -> SIGKILL.
killall legacyScreenSaver 2>/dev/null || true
killall WallpaperAgent 2>/dev/null || true
killall ScreenSaverEngine 2>/dev/null || true
killall "System Settings" 2>/dev/null || true
# Give the kernel a moment to release the mappings.
sleep 1

rm -rf "$DEST"
cp -R "$SAVER" "$DEST"

# Re-sign after the copy so the on-disk mtime matches the signed code directory.
codesign --force --sign - "$DEST/Contents/MacOS/SlidersVortex"
codesign --force --sign - "$DEST"

echo "Installed to: $DEST"
codesign -dv "$DEST" 2>&1 | head -4
