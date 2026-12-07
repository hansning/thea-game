#!/bin/bash
# tools/art_stress/make-zip.sh: packs the art stress test for the handheld.
# Run from the repo folder:  bash tools/art_stress/make-zip.sh
set -e
cd "$(dirname "$0")/../.."
OUT=build/art_stress
rm -rf "$OUT" build/thea-art-stress.zip
mkdir -p "$OUT/theaartstress/gamedata"
cp tools/art_stress/TheaArtStress.sh "$OUT/"
cp tools/art_stress/main.lua tools/art_stress/conf.lua "$OUT/theaartstress/gamedata/"
(cd "$OUT" && zip -q -r ../thea-art-stress.zip .)
echo "Done: build/thea-art-stress.zip (unzip into the SD card's ports folder)"
