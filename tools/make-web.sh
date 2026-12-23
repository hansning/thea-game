#!/bin/bash
# tools/make-web.sh: builds the browser version of Thea with love.js.
# Run from the repo folder:  bash tools/make-web.sh
# Needs Node.js (for npx). Result: build/web/ (open it through a web server,
# or let Claude publish it as the private "Thea (browser)" artifact).
#
# How it works: the game files are zipped into game.love, love.js turns that
# into a web page (compatibility mode, works in every browser), and then our
# own page from web/index.html replaces the plain one love.js makes.
# Needs: node (npx), zip, python3.

set -e
cd "$(dirname "$0")/.."

rm -rf build/web build/game.love build/copy
mkdir -p build/copy
cp -R main.lua conf.lua src data assets build/copy/

# The paintings are shrunk in that copy only (tools/shrink_art.py), so the page loads quicker.
if ! PYTHONPATH=build/pylib python3 -c "import imagequant, PIL" 2>/dev/null; then
  python3 -m pip install -q --target build/pylib imagequant pillow 2>/dev/null || true
fi
PYTHONPATH=build/pylib python3 tools/shrink_art.py build/copy build/small-art
# (building paintings nothing uses at the moment stay out: the private page can only be so big.
# If one is used again, take its line out here.)
B=assets/sprites/painted/buildings
(cd build/copy && zip -q -9 -r ../game.love . -x '*.DS_Store' \
  "$B/bakery_green*" "$B/g_green_house*" "$B/g_inn*" "$B/shop_red*")
rm -rf build/copy

npx --yes love.js@11.4.1 -c -t Thea -m 67108864 build/game.love build/web
cp web/index.html build/web/index.html
rm -rf build/web/theme     # love.js's own styles; our page doesn't use them

# Claude's artifact pages can't serve a .data file, so the game's files go
# inside three scripts instead (game-data.js, -2 and -3), and game.js is taught to read them
# from there rather than downloading game.data.
python3 tools/web_pack_data.py build/web
rm build/web/game.data

echo "Done. The browser version is in build/web/"
ls -la build/web
