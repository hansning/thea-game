#!/bin/bash
# Rough R36 Max frame-rate estimate from this (cloud or PC) machine.
# Usage: bash tools/r36/estimate.sh [git commit, default: the working copy]
# Runs the farm, the area map and the town for a few seconds each in a hidden
# window, times the game's own work per frame, and turns that into a guess at
# the handheld's frame rate with the formula in tools/r36/calibration.txt
# (fitted to Hans's real readings). Needs love, xvfb-run and python3.
# Careful: canvas pictures are really painted, by this machine's processor. Since the greenhouse
# room behind glass became one (2026-12-22), the farm and house look about 3x slower here than
# they are. Compare commits with canvas draws skipped too before blaming the game.
set -e
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="$(mktemp -d)"
if [ -n "$1" ]; then
  git -C "$REPO" archive "$1" | tar -x -C "$WORK"
else
  cp -r "$REPO"/. "$WORK"/ && rm -rf "$WORK/.git" "$WORK/build" "$WORK/art_raw"
fi
cat "$REPO/tools/r36/estimate.lua" >> "$WORK/main.lua"
for scene in farm house store map town; do
  ms=$(R36_SCENE=$scene timeout 120 xvfb-run -a -s "-screen 0 800x800x24" love "$WORK" 2>/dev/null | awk '/^R36/ {print $3, $4}')
  python3 - "$scene" $ms "$REPO/tools/r36/calibration.txt" <<'PY'
import sys
scene, ms, calls, cal = sys.argv[1], float(sys.argv[2]), float(sys.argv[3]), sys.argv[4]
k = {}
for line in open(cal):
    if "=" in line and not line.startswith("#"):
        name, value = line.split("=")
        k[name.strip()] = float(value)
est = 1000 / (k["a"] * ms + k["c"] * calls + k["b"])
print("%-5s  %.2f ms, %d drawing calls here  ->  about %d fps on the R36 (rough)" % (scene, ms, calls, min(60, round(est))))
PY
done
rm -rf "$WORK"
