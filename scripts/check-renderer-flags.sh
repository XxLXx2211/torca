#!/bin/sh
# Regression probe: guards the hb.h include-path fix (see docs/ARCHITECTURE.md).
set -eu
grep -q -- '-I/usr/include/harfbuzz' scripts/ci-screenshot.sh
grep -q -- '-I/usr/include/freetype2' scripts/ci-screenshot.sh
grep -q 'could not build the renderer' docs/ARCHITECTURE.md
file docs/demo.png | grep -q 'PNG image data'
grep -q 'continue-on-error: true' .github/workflows/ci.yml
echo "renderer flags probe: ok"
