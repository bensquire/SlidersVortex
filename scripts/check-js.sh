#!/bin/bash
# Syntax-check the inline JavaScript in Resources/vortex.html.
#
# The shader <script> blocks carry a type attribute and hold GLSL, not JS, so
# only the bare <script> block (the scene's IIFE) is extracted. A syntax error
# in there costs a black screensaver and no visible diagnostic, which is
# exactly the kind of thing a build should catch instead.
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v node >/dev/null 2>&1; then
    echo "check-js: node not found — skipping JS syntax check"
    exit 0
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

awk '/<script>/{flag=1; next} /<\/script>/{flag=0} flag' \
    Resources/vortex.html >"$TMP/inline.js"

if [[ ! -s "$TMP/inline.js" ]]; then
    echo "check-js: no inline <script> block found in Resources/vortex.html" >&2
    exit 1
fi

node --check "$TMP/inline.js"
echo "check-js: inline JS parses ($(wc -l <"$TMP/inline.js" | tr -d ' ') lines)"
