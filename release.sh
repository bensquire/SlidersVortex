#!/bin/bash
# Build and package the screensaver as a distributable zip.
#   VERSION=1.1.0 ./release.sh
#
# The bundle is ad-hoc self-signed, so it is not notarized: macOS quarantines
# it on download and the recipient has to clear that flag once (see README).
set -euo pipefail

cd "$(dirname "$0")"

export VERSION="${VERSION:-}"
./build.sh

ZIP="dist/SlidersVortex${VERSION:+-$VERSION}.zip"
scripts/make-zip.sh SlidersVortex.saver "$ZIP"
