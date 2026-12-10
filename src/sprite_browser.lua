-- src/sprite_browser.lua: a testing page that shows every painted sprite
-- (data/painted.lua sheets), one pose at a time, playing at its own speed.
-- Opened from the pause menu while testing mode is on (data/testing.lua).
--   Up / Down     the previous / next sheet
--   Left / Right  the previous / next pose on that sheet
--   A             mirror it (the game mirrors many sprites for left-facing)
--   B             back to the pause menu

local screen = require("src.screen")
local palette = require("data.palette")
local hud = require("src.hud")
local sprites = require("src.sprites")
local paintedData = require("data.painted")

local browser = {}

-- Every loaded sheet and its pose names, sorted so the order stays the same
local list
local function build()
  list = {}
  for id, def in pairs(paintedData.sheets or {}) do
    if sprites.hasPainted(id) then
      local poses = {}
      for name in pairs(def.poses or {}) do poses[#poses + 1] = name end
      table.sort(poses)
      if #poses > 0 then list[#list + 1] = { id = id, def = def, poses = poses } end
    end
  end
  table.sort(list, function(a, b) return a.id < b.id end)
end

local opened = 0   -- when the current pose started showing (so animations start at frame 1)

-- fromGame = opened by its own button (B then goes back to the game, not
-- to the pause menu)
function browser.open(state, fromGame)
  if not list then build() end
  state.spritesFromGame = fromGame
  state.menu = "sprites"
  state.spriteSheet = state.spriteSheet or 1
  state.spritePose = state.spritePose or 1
  opened = love.timer.getTime()
end

function browser.update(state, input, onBack)
  if not list then build() end
  if #list == 0 or input.wasPressed("back") then onBack(); return end
  local n = #list
  local sheet = state.spriteSheet
  if input.wasPressed("down") then state.spriteSheet, state.spritePose = sheet % n + 1, 1 end
  if input.wasPressed("up") then state.spriteSheet, state.spritePose = (sheet - 2) % n + 1, 1 end
  local poses = list[state.spriteSheet].poses
  if input.wasPressed("right") then state.spritePose = state.spritePose % #poses + 1 end
  if input.wasPressed("left") then state.spritePose = (state.spritePose - 2) % #poses + 1 end
  if input.wasPressed("confirm") then state.spriteFlip = not state.spriteFlip end
  if sheet ~= state.spriteSheet or input.wasPressed("left") or input.wasPressed("right") then
    opened = love.timer.getTime()
  end
end

function browser.draw(state)
  love.graphics.setColor(palette.get("ink", 0.85))
  love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
  if not list or #list == 0 then return end
  local entry = list[state.spriteSheet] or list[1]
  local poseName = entry.poses[state.spritePose] or entry.poses[1]
  local pose = entry.def.poses[poseName]
  local fw, fh = entry.def.frame[1], entry.def.frame[2]

  -- a checked floor so see-through edges show
  local cx, cy = screen.W / 2, screen.H * 0.62
  love.graphics.setColor(palette.get("grass", 0.9))
  love.graphics.ellipse("fill", cx, cy, 150, 40)

  -- the sprite, big: as tall as about 40% of the screen
  local scale = (screen.H * 0.4) / (fh * paintedData.scale)
  local exact = sprites.exact
  sprites.exact = true            -- (no snapping to the world's pixels here)
  love.graphics.setColor(1, 1, 1)
  sprites.drawPainted(entry.id, poseName, love.timer.getTime() - opened, cx, cy, state.spriteFlip, scale)
  sprites.exact = exact

  -- what it is
  love.graphics.setFont(hud.font)
  love.graphics.setColor(palette.get("wheat_light"))
  love.graphics.printf(entry.id, 20, 24, screen.W - 40, "center")
  love.graphics.setFont(hud.smallFont)
  love.graphics.setColor(palette.get("cream"))
  local frames = pose.frames and #pose.frames or 1
  local lh = hud.smallFont:getHeight()
  local top = 24 + hud.font:getHeight() + 8
  love.graphics.printf(string.format("sheet %d of %d   pose %d of %d: %s", state.spriteSheet, #list,
    state.spritePose, #entry.poses, poseName), 20, top, screen.W - 40, "center")
  love.graphics.printf(string.format("%s   frame %dx%d   %d frame%s at %s fps%s", entry.def.file or "",
    fw, fh, frames, frames == 1 and "" or "s", tostring(pose.fps or "-"), state.spriteFlip and "   (mirrored)" or ""),
    20, top + lh + 4, screen.W - 40, "center")
  love.graphics.setColor(palette.get("driftwood"))
  love.graphics.printf("Up/Down sheet   Left/Right pose   A mirror   B back",
    10, screen.H - lh - 16, screen.W - 20, "center")
end

return browser
