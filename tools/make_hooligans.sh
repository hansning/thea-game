#!/bin/bash
# Makes assets/sprites/painted/hooligans.png: stand-in pictures of Dez and Pim, the two
# teenagers in Bramblewick (data/villagers.lua), until they have paintings of their own.
# They're Thea and Leo's own painted clothes and haircuts in other colours, put together
# by the game's dresser (src/wardrobe.lua). Needs LÖVE 11.5:   bash tools/make_hooligans.sh
cd "$(dirname "$0")/.." || exit 1
root=$(pwd); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
for d in src data assets; do ln -s "$root/$d" "$work/$d"; done
cat > "$work/conf.lua" <<'LUA'
function love.conf(t) t.identity = "hooligans"; t.window.width, t.window.height = 100, 100; t.modules.audio = false end
LUA
cat > "$work/main.lua" <<'LUA'
local who = {
  { "thea", { top = "base.hoodie_sage", bottom = "base.jeans", shoes = "base.boots", hat = "base.toque" },
    { skin = "base.skin_porcelain", hair = "base.hair_black", style = "base.style_pixie" } },
  { "theo", { top = "base.hoodie_rust", bottom = "base.sweatpants", shoes = "base.boots" },
    { skin = "base.skin_painted", hair = "base.hair_red", style = "base.style_curls" } },
}
local W, H = 96, 124          -- one picture, with room over the head for the toque
function love.load()
  local sprites, wardrobe = require("src.sprites"), require("src.wardrobe")
  local out = love.image.newImageData(W * 4, H * 2)
  for row, w in ipairs(who) do
    wardrobe.dress(w[1], w[2], w[3])
    local sheet = sprites.painted["base.worn"]
    local fw, fh = sheet.def.frame[1], sheet.def.frame[2]
    local canvas = love.graphics.newCanvas(sheet.image:getDimensions())
    love.graphics.setCanvas(canvas); love.graphics.setBlendMode("replace", "premultiplied")
    love.graphics.draw(sheet.image); love.graphics.setCanvas()
    local data = canvas:newImageData()
    -- standing, a step, standing from behind, a step from behind
    for i, at in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
      out:paste(data, (i - 1) * W, (row - 1) * H + H - fh, at[1] * fw, at[2] * fh, fw, fh)
    end
  end
  local file = assert(io.open(os.getenv("OUT"), "wb"))
  file:write(out:encode("png"):getString()); file:close()
  love.event.quit()
end
LUA
run="love"; command -v xvfb-run >/dev/null && [ -z "$DISPLAY" ] && run="xvfb-run -a love"
OUT="$root/assets/sprites/painted/hooligans.png" SDL_AUDIODRIVER=dummy $run "$work"
