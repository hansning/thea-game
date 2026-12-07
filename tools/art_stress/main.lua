-- tools/art_stress/main.lua: a stress test for painterly art on the R36 Max.
--
-- This is a separate little LÖVE program, not part of the game. It answers
-- one question: can the handheld draw soft, painterly sprites at twice the
-- game's pixel size, smoothly, at 60 frames a second?
--
-- What it does, by itself, in about a minute:
--   1. The first time, it paints four 1024x1024 placeholder sheets (soft
--      edges, gradients, brush-like streaks: no real art) and saves them as
--      PNG files in its save folder. Later runs reuse them.
--   2. It times how long each PNG takes to load.
--   3. It runs five scenes, each for a few seconds, and measures the speed:
--      today's way of drawing (a 400x400 canvas, hard pixels) and the
--      painterly way (an 800x800 canvas, art at 2x, smooth filtering),
--      with more and more things on screen.
--   4. It shows a results table and writes it to results.txt (and log.txt
--      on the handheld). Press any button to run it again.
--
-- Run on a PC:  love tools/art_stress
-- Run on the handheld: see tools/art_stress/README.md

local SHEET = 1024             -- each test sheet is 1024x1024 pixels (4 MB in video memory)
local WARM, MEASURE = 1.5, 4   -- seconds to settle, then seconds to measure, per scene

-- The kinds of picture on the sheets. Sizes are the painterly (2x) sizes:
-- Thea is 24x48 in the game today, so 48x96 here.
local KINDS = {
  { name = "chars",  w = 48, h = 96 },   -- people and animals
  { name = "trees",  w = 96, h = 144 },  -- trees (48x72 today)
  { name = "ground", w = 64, h = 32 },   -- ground diamonds (32x16 today)
  { name = "props",  w = 64, h = 64 },   -- crops, shadows, small things
}

local SCENES = {
  { label = "Today: 400 canvas, hard pixels, 100 things", hd = false, things = 100 },
  { label = "Painterly 2x: 800 canvas, 100 things",       hd = true,  things = 100 },
  { label = "Painterly 2x: 250 things + light layers",    hd = true,  things = 250, light = true },
  { label = "Painterly 2x: 500 things + light layers",    hd = true,  things = 500, light = true },
  { label = "Painterly 2x: 250 things, 12 sheets (48 MB)", hd = true, things = 250, light = true, extra = true },
}

local images = {}      -- images[kind name] = the sheet
local extraImages = {} -- eight more copies, only to fill video memory
local quads = {}       -- quads[kind name] = list of frames
local loadTimes = {}   -- text lines about loading
local results = {}
local phase = "prepare"
local prepStep = 1
local sceneIndex, sceneTime, frames, frameSum, worst, calls = 1, 0, 0, 0, 0, 0
local small, big       -- canvases: 400x400 (today) and 800x800
local things = {}      -- the things on screen in the current scene
local groundBatch      -- the ground, drawn in one go (the game uses one mesh)
local font, smallFont
local clock = 0

---------------------------------------------------------------------------
-- Painting the placeholder sheets
---------------------------------------------------------------------------

local function smooth(e0, e1, x)            -- 0 below e0, 1 above e1, soft between
  local t = math.max(0, math.min(1, (x - e0) / (e1 - e0)))
  return t * t * (3 - 2 * t)
end

-- How "inside" a cell's shape a point is: 1 inside, 0 outside, soft at the edge.
-- u, v go from 0 to 1 across the cell.
local function shapeOf(kind, u, v, wobble)
  if kind == "ground" then                  -- a diamond, nearly solid to its edge
    local d = math.abs(u - 0.5) * 2 + math.abs(v - 0.5) * 2
    return 1 - smooth(0.94, 1.0, d)
  elseif kind == "trees" then               -- a round canopy on a trunk
    local cx, cy = (u - 0.5) / 0.46, (v - 0.38) / 0.36
    local canopy = 1 - smooth(0.75, 1.0, math.sqrt(cx * cx + cy * cy) + wobble * 0.18)
    local trunk = (math.abs(u - 0.5) < 0.07 and v > 0.6 and v < 0.97) and 1 or 0
    return math.max(canopy, trunk)
  elseif kind == "chars" then               -- a body and a head
    local bx, by = (u - 0.5) / 0.36, (v - 0.68) / 0.3
    local hx, hy = (u - 0.5) / 0.3, (v - 0.27) / 0.16
    local body = 1 - smooth(0.8, 1.0, math.sqrt(bx * bx + by * by) + wobble * 0.08)
    local head = 1 - smooth(0.8, 1.0, math.sqrt(hx * hx + hy * hy) + wobble * 0.08)
    return math.max(body, head)
  else                                      -- props: a soft blob
    local x, y = (u - 0.5) / 0.45, (v - 0.55) / 0.4
    return 1 - smooth(0.6, 1.0, math.sqrt(x * x + y * y) + wobble * 0.15)
  end
end

local BASE_COLOURS = {                      -- rough painterly colours, only for testing
  chars = { { 0.72, 0.30, 0.35 }, { 0.30, 0.38, 0.55 }, { 0.62, 0.50, 0.32 } },
  trees = { { 0.30, 0.48, 0.30 }, { 0.62, 0.42, 0.20 }, { 0.40, 0.55, 0.42 } },
  ground = { { 0.45, 0.58, 0.32 }, { 0.52, 0.42, 0.30 }, { 0.58, 0.62, 0.40 } },
  props = { { 0.80, 0.62, 0.30 }, { 0.20, 0.18, 0.22 }, { 0.62, 0.30, 0.40 } },
}

local function paintSheet(kind)
  local cw, ch = kind.w, kind.h
  local cols = math.floor(SHEET / cw)
  local data = love.image.newImageData(SHEET, SHEET)
  local noise = love.math.noise
  data:mapPixel(function(x, y)
    local col, row = math.floor(x / cw), math.floor(y / ch)
    local u, v = (x % cw + 0.5) / cw, (y % ch + 0.5) / ch
    local cell = row * cols + col
    local wobble = noise(x * 0.06, y * 0.06, cell) - 0.5
    local a = shapeOf(kind.name, u, v, wobble)
    local base = BASE_COLOURS[kind.name][cell % 3 + 1]
    -- brush-like streaks and grain, plus light from the top left
    local streak = noise(x * 0.02 + y * 0.09, y * 0.015, cell * 0.37) - 0.5
    local light = 1.15 - 0.35 * (u * 0.4 + v * 0.6)
    local k = light + streak * 0.35
    -- Colour is kept even where the picture is see-through, so smooth
    -- filtering never pulls in dark edges ("fringes") around soft shapes.
    return math.min(1, base[1] * k), math.min(1, base[2] * k), math.min(1, base[3] * k),
      (kind.name == "ground") and a or a * (0.92 + 0.08 * streak)
  end)
  return data
end

local function cutFrames(kind, image)
  local list = {}
  local cols, rows = math.floor(SHEET / kind.w), math.floor(SHEET / kind.h)
  for r = 0, rows - 1 do
    for c = 0, cols - 1 do
      table.insert(list, love.graphics.newQuad(c * kind.w, r * kind.h, kind.w, kind.h, SHEET, SHEET))
    end
  end
  return list
end

-- One step of getting ready per frame, so the screen can say what's happening.
local function prepare()
  local kind = KINDS[prepStep]
  if kind then
    local file = "sheet_" .. kind.name .. ".png"
    if not love.filesystem.getInfo(file) then
      local t0 = love.timer.getTime()
      local data = paintSheet(kind)
      data:encode("png", file)
      table.insert(loadTimes, string.format("Painted %s once (first run only): %.1f s",
        file, love.timer.getTime() - t0))
    end
    local t0 = love.timer.getTime()
    images[kind.name] = love.graphics.newImage(file)
    local ms = (love.timer.getTime() - t0) * 1000
    local kb = love.filesystem.getInfo(file).size / 1024
    table.insert(loadTimes, string.format("Loaded %s (%d KB on disk): %d ms", file, kb, ms))
    quads[kind.name] = cutFrames(kind, images[kind.name])
    prepStep = prepStep + 1
    return
  end
  small = love.graphics.newCanvas(400, 400)
  big = love.graphics.newCanvas(800, 800)
  big:setFilter("linear", "linear")
  phase = "run"
end

---------------------------------------------------------------------------
-- The scenes
---------------------------------------------------------------------------

local function setFilters(hd)
  local f = hd and "linear" or "nearest"
  for _, img in pairs(images) do img:setFilter(f, f) end
  for _, img in ipairs(extraImages) do img:setFilter(f, f) end
end

local function startScene(i)
  local s = SCENES[i]
  sceneIndex, sceneTime, frames, frameSum, worst = i, 0, 0, 0, 0
  if s.extra and #extraImages == 0 then
    -- load the same four files twice more: 8 more sheets in video memory
    for _ = 1, 2 do
      for _, kind in ipairs(KINDS) do
        table.insert(extraImages, love.graphics.newImage("sheet_" .. kind.name .. ".png"))
      end
    end
  end
  setFilters(s.hd)
  -- the ground: diamonds 32x16 (world units) covering the 400x400 view
  groundBatch = love.graphics.newSpriteBatch(images.ground, 1000)
  for r = -2, 54 do
    for c = -1, 13 do
      local q = quads.ground[(r * 15 + c) % #quads.ground + 1]
      groundBatch:add(q, c * 32 + (r % 2) * 16 - 16, r * 8 - 16, 0, 0.5, 0.5)
    end
  end
  -- things: mostly characters, some trees and props, each with a soft shadow
  things = {}
  local rng = love.math.newRandomGenerator(i)
  for n = 1, s.things do
    local pick = n % 10
    local kind = (pick < 6) and "chars" or (pick < 8 and "props" or "trees")
    local pool = images[kind]
    if s.extra and n % 3 == 0 then        -- spread draws over the extra sheets too
      local k = ({ chars = 1, trees = 2, ground = 3, props = 4 })[kind]
      pool = extraImages[k + 4 * (n % 2)]
    end
    table.insert(things, {
      kind = kind, image = pool, x = rng:random(-20, 420), y = rng:random(0, 440),
      frame = rng:random(1, #quads[kind]), speed = rng:random() * 30 - 15,
    })
  end
end

-- Draw the world in logical 400x400 units, the way the game does.
local function drawWorld(s)
  local cam = math.sin(clock * 0.5) * 6     -- a slow camera drift
  love.graphics.push()
  love.graphics.translate(math.floor(cam + 0.5), 0)
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(groundBatch)
  -- the game sorts standing things by depth every frame; so do we
  table.sort(things, function(a, b) return a.y < b.y end)
  local shadow = quads.props[1]
  for _, t in ipairs(things) do
    local k = KINDS[({ chars = 1, trees = 2, ground = 3, props = 4 })[t.kind]]
    local q = quads[t.kind][t.frame]
    local x, y = math.floor(t.x + 0.5), math.floor(t.y + 0.5)
    love.graphics.setColor(0, 0, 0, 0.25)   -- soft shadow under it
    love.graphics.draw(images.props, shadow, x, y, 0, 0.4, 0.15, 32, 32)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(t.image, q, x, y, 0, 0.5, 0.5, k.w / 2, k.h)   -- 2x art at half size
  end
  love.graphics.pop()
  if s.light then                            -- two see-through layers over everything,
    love.graphics.setColor(1, 0.85, 0.6, 0.12) -- like evening light and a tint
    love.graphics.rectangle("fill", 0, 0, 400, 400)
    love.graphics.setColor(0.2, 0.2, 0.4, 0.15)
    love.graphics.rectangle("fill", 0, 0, 400, 400)
  end
end

local function finishScene()
  local s = SCENES[sceneIndex]
  local avg = frameSum / math.max(1, frames)
  local fps = 1 / avg
  local verdict = fps >= 75 and "fine" or (fps >= 60 and "tight" or "too slow")
  local stats = love.graphics.getStats()
  table.insert(results, string.format("%-46s %5.0f fps  avg %4.1f ms  worst %5.1f ms  %4d draws  %3.0f MB video  %s",
    s.label, fps, avg * 1000, worst * 1000, calls, stats.texturememory / 1048576, verdict))
  if sceneIndex < #SCENES then startScene(sceneIndex + 1) else
    phase = "done"
    local text = "Thea painterly art stress test\n" .. table.concat(loadTimes, "\n") .. "\n\n"
      .. table.concat(results, "\n") .. string.format("\nLua memory: %.1f MB\n", collectgarbage("count") / 1024)
    print(text)
    love.filesystem.write("results.txt", text)
  end
end

---------------------------------------------------------------------------
-- LÖVE callbacks
---------------------------------------------------------------------------

function love.load()
  font = love.graphics.newFont(20)
  smallFont = love.graphics.newFont(13)
end

function love.update(dt)
  clock = clock + dt
  if phase == "prepare" then prepare() if phase == "run" then startScene(1) end return end
  if phase ~= "run" then return end
  for _, t in ipairs(things) do               -- things wander and change frame
    t.x = t.x + t.speed * dt
    if t.x > 420 then t.x = -20 elseif t.x < -20 then t.x = 420 end
  end
  if math.floor(clock * 8) ~= math.floor((clock - dt) * 8) then
    for _, t in ipairs(things) do t.frame = t.frame % #quads[t.kind] + 1 end
  end
  sceneTime = sceneTime + dt
  if sceneTime > WARM then
    frames, frameSum, worst = frames + 1, frameSum + dt, math.max(worst, dt)
  end
  if sceneTime > WARM + MEASURE then finishScene() end
end

function love.draw()
  love.graphics.setFont(font)
  if phase == "prepare" then
    love.graphics.print("Getting ready... (the first run paints test pictures,\nwhich can take a minute)", 30, 30)
    love.graphics.setFont(smallFont)
    love.graphics.print(table.concat(loadTimes, "\n"), 30, 110)
    return
  end
  if phase == "run" then
    local s = SCENES[sceneIndex]
    love.graphics.reset()
    if s.hd then
      -- painterly: draw the world straight onto the 800x800 canvas at 2x
      love.graphics.setCanvas(big)
      love.graphics.clear(0.1, 0.1, 0.12)
      love.graphics.push()
      love.graphics.scale(2)
      drawWorld(s)
      love.graphics.pop()
    else
      -- today: the 400x400 canvas, then blown up 2x with hard edges
      love.graphics.setCanvas(small)
      love.graphics.clear(0.1, 0.1, 0.12)
      drawWorld(s)
      love.graphics.setCanvas(big)
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(small, 0, 0, 0, 2, 2)
    end
    love.graphics.setCanvas()
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(big, 0, 0, 0, 720 / 800, 720 / 800)   -- then smoothly down to 720
    calls = love.graphics.getStats().drawcalls
    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle("fill", 0, 0, 720, 64)
    love.graphics.setColor(1, 1, 1)
    love.graphics.print(string.format("%d/%d  %s", sceneIndex, #SCENES, s.label), 12, 6)
    love.graphics.print(string.format("%d fps", love.timer.getFPS()), 12, 34)
    return
  end
  -- done: the results table
  love.graphics.print("Results (also in results.txt). Any button: run again.", 20, 20)
  love.graphics.setFont(smallFont)
  local y = 70
  for _, line in ipairs(loadTimes) do love.graphics.print(line, 20, y) y = y + 18 end
  y = y + 14
  for _, line in ipairs(results) do
    -- the long line, split in two so it fits the square screen
    local label, rest = line:sub(1, 46), line:sub(48)
    love.graphics.print(label, 20, y)
    love.graphics.print("    " .. rest, 20, y + 17)
    y = y + 44
  end
end

local function again()
  if phase == "done" then results = {} startScene(1) phase = "run" end
end
function love.keypressed(key) if key == "escape" then love.event.quit() else again() end end
function love.gamepadpressed() again() end
