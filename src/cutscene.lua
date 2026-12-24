-- src/cutscene.lua: plays a little scene in the game itself (the intro).
--
-- The scene is data (data/cutscenes.lua): a list of steps such as "walk
-- there", "say this", "glide the camera there". While a scene plays, the
-- player's buttons don't move Thea and world time stands still; this file
-- moves her, aims the camera and draws the speech box, the black bars and
-- the fades. A hurries a line on; B (or Start, or Select) skips the scene.
--
-- Nothing here is saved: a scene that's cut short by quitting just doesn't
-- play again.

local screen = require("src.screen")
local palette = require("data.palette")
local hud = require("src.hud")
local frame = require("src.frame")
local sprites = require("src.sprites")
local scenes = require("data.cutscenes")

local cutscene = { active = false }

local BAR = 56            -- height of the black bars, top and bottom (logical pixels)
local LETTERS = 45        -- how fast a line types out, letters a second

local steps, index, running, ctx
local cam                 -- where the camera looks { x, y } (world pixels)
local follow              -- the camera is drifting after Thea
local fade = 0            -- 0 = clear, 1 = all dark
local bars = 0            -- 0 = no bars, 1 = bars all the way in
local barsOut = 0         -- after the scene: the bars slide away
local animals = {}        -- the scene's own animals, by name (the farm's real ones take no part)
local card, line          -- what's on screen: the title card, the speech box

local function tileToWorld(col, row)
  local T = ctx.map.TILE
  return (col - 0.5) * T, (row - 0.5) * T + (ctx.map.regions.farm.first - 1) * T
end

local function ease(x) return x * x * (3 - 2 * x) end

local function finish()
  cutscene.active, animals = false, {}
  card, line, fade = nil, nil, 0
  barsOut = bars
  if ctx.onDone then ctx.onDone() end
end

-- Start a step. Each running step is a small table with an update(dt)
-- that returns true when it's done.
local function begin(step)
  local kind = step[1]
  local p = ctx.player
  if kind == "black" then
    fade = 1
    return nil
  elseif kind == "look" then
    local x, y = tileToWorld(step[2], step[3])
    cam, follow = { x = x, y = y }, false
    return nil
  elseif kind == "follow" then
    follow = true
    return nil
  elseif kind == "place" then
    p.x, p.y = tileToWorld(step[2], step[3])
    p.facing = step[4] or p.facing
    return nil
  elseif kind == "face" then
    p.facing = step[2]
    return nil
  elseif kind == "fadeIn" or kind == "fadeOut" then
    local t, len, from = 0, step[2] or 1, fade
    local to = kind == "fadeIn" and 0 or 1
    return { update = function(dt)
      t = t + dt
      fade = from + (to - from) * math.min(1, t / len)
      return t >= len
    end }
  elseif kind == "pan" then
    local fromX, fromY = cam.x, cam.y
    local toX, toY = tileToWorld(step[2], step[3])
    local t, len = 0, step[4] or 3
    follow = false
    return { update = function(dt)
      t = t + dt
      local e = ease(math.min(1, t / len))
      cam.x, cam.y = fromX + (toX - fromX) * e, fromY + (toY - fromY) * e
      return t >= len
    end }
  elseif kind == "walk" then
    local toX, toY = tileToWorld(step[2], step[3])
    return { update = function(dt)
      local dx, dy = toX - p.x, toY - p.y
      local d = math.sqrt(dx * dx + dy * dy)
      local stride = p.speed * dt
      if d <= stride then
        p.x, p.y = toX, toY
        p.animate(dt, 0, 0)
        return true
      end
      -- (straight there: the scene's paths are chosen to be clear, so
      -- nothing needs to bump into fences)
      p.x, p.y = p.x + dx / d * stride, p.y + dy / d * stride
      p.animate(dt, dx / d, dy / d)
      return false
    end }
  elseif kind == "animal" then
    local x, y = tileToWorld(step[3], step[4])
    animals[step[2]] = { kind = step[2], x = x, y = y, pose = step[5] or "stand", side = p.x < x and -1 or 1 }
    return nil
  elseif kind == "gone" then
    animals[step[2]] = nil
    return nil
  elseif kind == "run" then
    local a = animals[step[2]]
    local toX, toY = tileToWorld(step[3], step[4])
    return { update = function(dt)
      if animals[a.kind] ~= a then return true end      -- (off the stage already)
      local dx, dy = toX - a.x, toY - a.y
      local d = math.sqrt(dx * dx + dy * dy)
      local stride = (step[5] or 90) * dt
      if d <= stride then
        a.x, a.y, a.pose = toX, toY, "stand"
        return true
      end
      a.x, a.y = a.x + dx / d * stride, a.y + dy / d * stride
      -- (on screen, right is +x and -y, and toward the viewer is +x and +y)
      a.pose, a.side, a.away = "run", dx - dy >= 0 and 1 or -1, dx + dy < 0
      return false
    end }
  elseif kind == "wait" then
    local t = 0
    return { update = function(dt) t = t + dt; return t >= step[2] end }
  elseif kind == "card" then
    card = { big = step[2], small = step[3], t = 0, len = step[4] or 4 }
    return { update = function(dt)
      card.t = card.t + dt
      if card.t >= card.len then card = nil return true end
      return false
    end, hurry = function() card.t = math.max(card.t, card.len - 0.6) end }
  elseif kind == "say" then
    local text = ctx.words(step[2])
    -- it stays up long enough to read, then moves on by itself
    local mine = { text = text, shown = 0, hold = 1 + #text / 20 }
    line = mine
    return { update = function(dt)
      if line ~= mine then return true end      -- (another line has taken its place)
      if line.shown < #text then
        line.shown = math.min(#text, line.shown + LETTERS * dt)
        return false
      end
      line.hold = line.hold - dt
      if line.hold <= 0 then line = nil return true end
      return false
    end, hurry = function()
      if line.shown < #text then line.shown = #text else line.hold = 0 end
    end }
  end
  return nil
end

-- Start the scene called name. c holds what the scene needs from the game:
--   player, map, words(text) (puts the hero's name in), onDone()
function cutscene.start(name, c)
  ctx = c
  steps, index, running = scenes[name], 0, {}
  cam = { x = c.player.x, y = c.player.y }
  follow, fade, bars, barsOut, card, line = true, 0, 0, 0, nil, nil
  cutscene.active, animals = steps ~= nil, {}
end

function cutscene.update(dt, input)
  if not cutscene.active then
    barsOut = math.max(0, barsOut - dt * 2)
    return
  end
  if input.wasPressed("back") or input.wasPressed("pause") or input.wasPressed("journal") then
    finish()
    return
  end
  if input.wasPressed("confirm") then
    for _, r in ipairs(running) do if r.hurry then r.hurry() end end
  end
  bars = math.min(1, bars + dt * 2)

  -- Steps start in order. A step marked go = true lets the next one start
  -- at once; any other step has to finish first.
  while true do
    local waiting = false
    for _, r in ipairs(running) do if not r.go then waiting = true end end
    if waiting or index >= #steps then break end
    index = index + 1
    local r = begin(steps[index])
    if r then r.go = steps[index].go; table.insert(running, r) end
  end
  for i = #running, 1, -1 do
    if running[i].update(dt) then table.remove(running, i) end
  end

  -- the camera drifts after Thea (no jump when a pan hands over to her)
  if follow then
    local k = math.min(1, dt * 3)
    cam.x = cam.x + (ctx.player.x - cam.x) * k
    cam.y = cam.y + (ctx.player.y - cam.y) * k
  end
  if index >= #steps and #running == 0 then finish() end
end

-- Where the camera looks while a scene plays (world pixels), or nil
function cutscene.view()
  if cutscene.active then return cam.x, cam.y end
end

-- The scene's animals, for world_draw's list of things to draw back to front
local FOX = { stand = "stand", sit = "sit" }
local RACCOON = { stand = "sit", eat = "eat", run = "prowl" }
function cutscene.addAnimals(add, standAt)
  for _, a in pairs(animals) do
    add(a.x, a.y, function() standAt(a.x, a.y, function()
      love.graphics.setColor(1, 1, 1)
      local now = love.timer.getTime()
      if a.kind == "fox" then       -- (its pictures face right, the raccoon's face left)
        local pose = FOX[a.pose] or (a.away and "walk_back" or "walk_front")
        sprites.drawPainted("base.red_fox_painted", pose, now, a.x, a.y + 2, a.side < 0)
      else
        sprites.drawPainted("base.raccoon_painted", RACCOON[a.pose], now, a.x, a.y + 4, a.side > 0)
      end
    end) end)
  end
end

-- The bars, the fade, the title card and the speech box, over the whole
-- screen (drawn after the world, in logical 720x720 coordinates)
function cutscene.draw()
  local b = cutscene.active and bars or barsOut
  if b <= 0 and fade <= 0 then return end
  local W, H = screen.W, screen.H
  if fade > 0 then
    love.graphics.setColor(palette.get("ink", fade))
    love.graphics.rectangle("fill", 0, 0, W, H)
  end
  local barH = math.floor(BAR * ease(b))
  love.graphics.setColor(palette.get("ink"))
  love.graphics.rectangle("fill", 0, 0, W, barH)
  love.graphics.rectangle("fill", 0, H - barH, W, barH)
  if not cutscene.active then return end

  screen.beginSquare()
  local S = screen.W
  -- how to skip, small, in the top bar
  love.graphics.setFont(hud.smallFont)
  love.graphics.setColor(palette.get("cream", 0.6 * bars))
  love.graphics.printf("B  skip", 0, barH - hud.smallFont:getHeight() - 10, S - 24, "right")

  if card then
    -- fades in and out
    local a = math.min(1, card.t / 0.8, (card.len - card.t) / 0.8)
    love.graphics.setFont(hud.titleFont)
    love.graphics.setColor(palette.get("cream", a))
    local y = H / 2 - hud.titleFont:getHeight()
    love.graphics.printf(card.big, 0, y, S, "center")
    if card.small then
      love.graphics.setFont(hud.font)
      love.graphics.setColor(palette.get("wheat", a))
      love.graphics.printf(card.small, 40, y + hud.titleFont:getHeight() + 12, S - 80, "center")
    end
  end

  if line then
    local f = hud.font
    local x, w = 36, S - 72
    local pad = 18
    local _, textH = hud.wrap(f, line.text, w - pad * 2)
    local nameH = hud.smallFont:getHeight()
    local h = textH + pad * 2
    local y = H - BAR - 20 - h
    frame.chip(x, y, w, h)
    -- the speaker's name on a tab above the box
    local name = ctx.name or ""
    local tabW = hud.smallFont:getWidth(name) + 28
    frame.chip(x + 20, y - nameH - 10, tabW, nameH + 12)
    love.graphics.setFont(hud.smallFont)
    love.graphics.setColor(palette.get("bark"))
    love.graphics.print(name, x + 34, y - nameH - 5)
    -- the words, typed out letter by letter (whole lines wrap from the
    -- start, so words don't jump from one line to the next as they type)
    love.graphics.setFont(f)
    love.graphics.setColor(palette.get("ink"))
    local lines = hud.wrap(f, line.text, w - pad * 2)
    -- (all of it once it's typed: counting the wraps can come out a letter short)
    local left = line.shown >= #line.text and 1e6 or math.floor(line.shown)
    for i, l in ipairs(lines) do
      if left <= 0 then break end
      love.graphics.print(l:sub(1, left), x + pad, y + pad + (i - 1) * f:getHeight())
      left = left - #l - 1     -- (the space the wrap took out)
    end
  end
  screen.endSquare()
end

return cutscene
