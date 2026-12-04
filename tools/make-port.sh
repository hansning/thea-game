#!/bin/bash
# tools/make-port.sh: builds a folder you can copy straight onto the
# R36 Max's SD card, into its "ports" folder.
# Run from the repo folder:  bash tools/make-port.sh
# Result: build/ports/Thea.sh and build/ports/thea/gamedata/...

set -e
cd "$(dirname "$0")/.."

OUT=build/ports
rm -rf build
mkdir -p "$OUT/thea/gamedata"

cp portmaster/Thea.sh "$OUT/Thea.sh"
cp main.lua conf.lua "$OUT/thea/gamedata/"
cp -R src data assets "$OUT/thea/gamedata/"

echo "Done. Copy everything inside build/ports/ into the ports folder on the SD card."
