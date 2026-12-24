-- src/chunks.lua: the big area map, a piece at a time.
--
-- The area map is 512 x 384 squares (data/overworld.lua "world"). Holding
-- every square at once would be wasteful on the handheld, so the map is cut
-- into chunks of 16 x 16 squares. Only the chunks around Thea are kept in
-- memory (5 x 5 of them); as she walks, new ones are made in front of her
-- and old ones behind her are let go. A chunk that's let go can always be
-- made again, exactly the same, because the land comes from a fixed seed.
--
-- The shape and heights come from Hans's topographical picture
-- (data/area_land.lua): Prince Edward County turned around, with mountains.
-- The detail (shores, woods, fields, marsh, bare rock) is shaped by smooth
-- "noise" (random-looking but repeatable). Heights run from 0 at the water
-- to about 15 on the peaks; gorges (data/overworld.lua) are cut into them.
--
-- Fog of war: squares Thea hasn't seen yet are hidden. Each chunk remembers
-- which of its squares she has seen. That memory is small and is kept (and
-- saved with the game) even after the chunk's land is let go.

local data = require("data.overworld")
local W = data.world
local N = W.chunk                       -- squares along a chunk's side

local chunks = {
  loaded = {},       -- loaded[cy][cx] = { letters = { row strings }, cx, cy }
  seen = {},         -- seen[cy][cx] = list of N*N numbers: 1 = seen, 0 = not yet
  count = 0,         -- how many chunks are loaded right now
  made = 0,          -- how many times a chunk has been made (for testing)
}

-- ------------------------------------------------------------ the land
-- A repeatable "random" number from 0 to 1 for a whole-number point. It
-- uses a shuffled list of the numbers 0 to 255 (shuffled the same way every
-- time, from the seed), looked up twice: plain arithmetic only, so it comes
-- out the same on the handheld, a PC and in the browser.
local perm = {}
do
  for i = 0, 255 do perm[i] = i end
  local r = W.seed % 2147483647
  for i = 255, 1, -1 do
    r = (r * 48271) % 2147483647                 -- a simple, repeatable dice roll
    local j = r % (i + 1)
    perm[i], perm[j] = perm[j], perm[i]
  end
end
local function hash(ix, iy, salt)
  local a = perm[(ix + salt * 59) % 256]
  local b = perm[(a + iy) % 256]
  return perm[(b + salt * 17 + math.floor(ix / 256) + math.floor(iy / 256) * 7) % 256] / 255
end

-- Smooth noise: random values on a coarse grid (every "size" squares),
-- blended smoothly in between, so land comes in soft blobs, not speckles.
local function smooth(t) return t * t * (3 - 2 * t) end
local function noise(col, row, size, salt)
  local fx, fy = col / size, row / size
  local ix, iy = math.floor(fx), math.floor(fy)
  local tx, ty = smooth(fx - ix), smooth(fy - iy)
  local a, b = hash(ix, iy, salt), hash(ix + 1, iy, salt)
  local c, d = hash(ix, iy + 1, salt), hash(ix + 1, iy + 1, salt)
  local top = a + (b - a) * tx
  local bottom = c + (d - c) * tx
  return top + (bottom - top) * ty
end

-- The traced land (one letter per 2 x 2 squares), as a height in levels:
-- 0 = water, and up in half levels
local traced, SCALE = data.land, data.landScale
local HEIGHT = {}
for i = 1, 9 do HEIGHT[48 + i] = i / 2 end             -- "1" to "9"
for i = 10, 35 do HEIGHT[55 + i] = i / 2 end           -- "A" to "Z"
HEIGHT[("s"):byte()] = 0.6                             -- the dunes
local function tracedAt(cx, cy)
  local line = traced[cy + 1]
  return line and cx >= 0 and cx < #line and HEIGHT[line:byte(cx + 1)] or 0
end
local function isDune(cx, cy)
  local line = traced[cy + 1]
  return line and line:sub(cx + 1, cx + 1) == "s"
end
-- Blend the four nearest letters: how high a square is, and how much of it
-- is land (0 = water, 1 = land)
local function landAt(col, row)
  local fx, fy = (col - 0.5) / SCALE - 0.5, (row - 0.5) / SCALE - 0.5
  local ix, iy = math.floor(fx), math.floor(fy)
  local tx, ty = fx - ix, fy - iy
  local a, b = tracedAt(ix, iy), tracedAt(ix + 1, iy)
  local c, d = tracedAt(ix, iy + 1), tracedAt(ix + 1, iy + 1)
  local function blend(p, q, r, s)
    local top, bottom = p + (q - p) * tx, r + (s - r) * tx
    return top + (bottom - top) * ty
  end
  local function dry(h) return h > 0 and 1 or 0 end
  return blend(a, b, c, d), blend(dry(a), dry(b), dry(c), dry(d))
end

-- The places (a block of squares each) and the roads, worked out once.
-- Each is kept in a table by square number, so finding one is quick.
local function id(col, row) return row * 4096 + col end
local placeAt, roadAt, clearing, placeCorner = {}, {}, {}, {}
local CLEAR = 6      -- open ground this far around a town or farm, so it shows
local woodsAround = {}   -- squares drawn as woods around a wild woods place
for _, p in pairs(data.places) do
  local b = p.block
  for row = b.row, b.row + b.h - 1 do
    for col = b.col, b.col + b.w - 1 do
      placeAt[id(col, row)] = p.letter
      placeCorner[id(col, row)] = id(b.col, b.row)   -- the whole block sits level, at its corner's height
    end
  end
  -- a wild woods place (the North Woods, "N") gets real woods all round it
  -- on the map, a rough circle about four squares out, so it reads as a forest
  if p.letter == "N" then
    local cc, cr = b.col + b.w / 2, b.row + b.h / 2
    for row = b.row - 6, b.row + b.h + 6 do
      for col = b.col - 6, b.col + b.w + 6 do
        local d = math.sqrt((col + 0.5 - cc) ^ 2 + (row + 0.5 - cr) ^ 2)
        if d < 4.5 + ((col * 7 + row * 13) % 5) * 0.4 then woodsAround[id(col, row)] = true end
      end
    end
  end
  -- towns and farms get cleared land around them (not the wild woods)
  if p.letter ~= "O" and p.letter ~= "H" and p.letter ~= "N" and p.letter ~= "I" then
    for row = b.row - CLEAR, b.row + b.h - 1 + CLEAR do
      for col = b.col - CLEAR, b.col + b.w - 1 + CLEAR do
        clearing[id(col, row)] = (p.wild and "wild") or clearing[id(col, row)] or true      -- (wild = open grass, no fields)
      end
    end
  end
end
-- a straight road between two points, one square at a time. When it steps
-- sideways and down at once, it fills the corner too, so Thea can always
-- follow it with the D-pad.
local function line(c1, r1, c2, r2)
  local steps = math.max(math.abs(c2 - c1), math.abs(r2 - r1), 1)
  local lastC, lastR = c1, r1
  for k = 0, steps do
    local c = math.floor(c1 + (c2 - c1) * k / steps + 0.5)
    local r = math.floor(r1 + (r2 - r1) * k / steps + 0.5)
    if c ~= lastC and r ~= lastR then roadAt[id(c, lastR)] = true end
    roadAt[id(c, r)] = true
    lastC, lastR = c, r
  end
end
for _, road in ipairs(data.roads) do
  for k = 1, #road - 1 do line(road[k][1], road[k][2], road[k + 1][1], road[k + 1][2]) end
end
-- Beside a road the land is kept dry (Hans, 2026-12-24: "some roads are in the
-- water"): 1 = the squares right beside it are grass, 2 = the next ones out
-- are at least shore. Where a road crosses a river or gorge it's a bridge.
local besideRoad = {}
do
  local dry = {}
  for k in pairs(roadAt) do dry[k] = true end
  for ring = 1, 2 do
    local out = {}
    for k in pairs(dry) do
      for dr = -1, 1 do
        for dc = -1, 1 do
          local n = k + dr * 4096 + dc
          if not dry[n] and not out[n] then out[n] = true; besideRoad[n] = ring end
        end
      end
    end
    for n in pairs(out) do dry[n] = true end
  end
  -- (not past the broken bridge: nobody can cross there)
  local bb = data.brokenBridge
  for row = bb.at[2] + 1, bb.at[2] + 6 do
    for col = bb.at[1] - 6, bb.at[1] + 6 do besideRoad[id(col, row)] = nil end
  end
end
-- Bays and rivers drawn on top of the sketch (data/overworld.lua waters):
-- each is a line of points { col, row, width }, and every square within that
-- width of the line is water (2), with a strip of shore around it (1).
local waterAt = {}
local nearWater = {}     -- how far from a river a square is (up to 8 squares), so the land eases down to it
-- Look at every square within "extra" of a line of { col, row, width }
-- points, and call fn(square's number, how far it is past the water's edge)
local function alongLine(w, extra, fn)
  for k = 1, #w - 1 do
    local a, b = w[k], w[k + 1]
    local reach = math.max(a[3], b[3]) + extra
    for row = math.floor(math.min(a[2], b[2]) - reach), math.ceil(math.max(a[2], b[2]) + reach) do
      for col = math.floor(math.min(a[1], b[1]) - reach), math.ceil(math.max(a[1], b[1]) + reach) do
        -- how far along the line this square is (t), and how far from it (d)
        local dx, dy = b[1] - a[1], b[2] - a[2]
        local t = math.max(0, math.min(1, ((col - a[1]) * dx + (row - a[2]) * dy) / (dx * dx + dy * dy)))
        local d = math.sqrt((col - a[1] - dx * t) ^ 2 + (row - a[2] - dy * t) ^ 2)
        fn(id(col, row), d - (a[3] + (b[3] - a[3]) * t))
      end
    end
  end
end
for _, w in ipairs(data.waters or {}) do
  alongLine(w, 9, function(k, d)
    if d <= 0 then waterAt[k] = 2
    elseif d <= 1.3 and not waterAt[k] then waterAt[k] = 1 end
    if d < (nearWater[k] or 8) then nearWater[k] = math.max(0, d) end
  end)
end
-- Gorges (data/overworld.lua gorges): water with no shore, and high rock right beside it.
-- gorgeAt = how far a square is past the water's edge (0 = in the river);
-- gorgeRim = how high the edge of the gorge stands there
local GORGE_SIDE = 4
local gorgeAt, gorgeRim = {}, {}
for _, g in ipairs(data.gorges or {}) do
  alongLine(g, GORGE_SIDE, function(k, d)
    if d <= GORGE_SIDE and d < (gorgeAt[k] or 99) then
      gorgeAt[k] = math.max(0, d)
      gorgeRim[k] = g.rim
      if d <= 0 then waterAt[k] = 2 end
    end
  end)
end

-- How high a square is, in levels: 0 at the water, about 15 on the peaks.
-- "high" is the traced height; a little noise makes the land roll.
local MAX_HEIGHT = 18
local function heightOf(col, row, letter, high)
  if letter == "~" or letter == "b" or letter == "r" then return 0 end
  local k = id(col, row)
  if waterAt[k] == 2 or (letter == "=" and high < 0.3) then
    return gorgeAt[k] and 0 or 1                         -- under a bridge
  end
  local roll = math.min(1, high / 3)
  local h = high + ((noise(col, row, 24, 8) - 0.5) * 1.2 + (noise(col, row, 9, 9) - 0.5) * 1.4) * roll
  -- craggy up on the bare rock: ribs and gullies
  if high > 7 then h = h + (noise(col, row, 4, 11) - 0.45) * math.min(1, (high - 7) / 3) * 5 end
  -- near a river the land eases gently down to the water
  local near = nearWater[k]
  if near then h = math.min(h, 1 + near * 0.45) end
  -- beside a gorge it stands up to the rim, then eases back to the land around it
  local g = gorgeAt[k]
  if g then
    local rim = gorgeRim[k]
    if h < rim then h = h + (rim - h) * math.min(1, math.max(0, (GORGE_SIDE - g) / (GORGE_SIDE - 2))) end
  end
  -- (in quarter levels, not whole ones: whole levels made the land look terraced)
  return math.max(1, math.min(MAX_HEIGHT, h))
end

-- Farmland comes in lots, like the County's own concession lots: neat
-- rectangles LOT_W x LOT_H squares, with a strip of grass (a hedgerow or
-- lane) between them, so fields read as plots from far above (Hans,
-- 2026-12-09). Each lot is ploughed ("f"), hay or pasture ("h"), or left as
-- grass. share = how many lots are farmed (more near towns and farms).
-- The lots lean and bend a little with the land, so they don't line up like
-- a chessboard (Hans, 2026-12-24: "very very square").
local LOT_W, LOT_H = 6, 5
local function lotAt(col, row)           -- which lot, and is this its hedgerow
  local c = math.floor(col + row * 0.22 + (noise(col, row, 13, 12) - 0.5) * 7)
  local r = math.floor(row - col * 0.12 + (noise(col, row, 15, 13) - 0.5) * 6)
  return math.floor(c / LOT_W), math.floor(r / LOT_H), c % LOT_W == 0 or r % LOT_H == 0
end
local function fieldLot(col, row, wet, share)
  local lc, lr, hedge = lotAt(col, row)
  if hedge then return "g" end                                     -- the hedgerow between lots
  local h = ((lc * 92821 + lr * 68917) % 1000) / 1000              -- one dice roll per lot
  if h > share + (0.45 - wet) then return "g" end
  return (h * 7) % 1 < 0.5 and "f" or "h"
end

-- Make up the letter for one square.
--   ~ water   b shore   g grass   t woods   f ploughed fields   h hay and pasture
--   m rocky hills   r marsh
local function makeLetter(col, row)  -- returns the letter, and the traced height
  -- the edge of the world is open water, so Thea can't walk off it
  if col < 4 or col > W.cols - 3 or row < 4 or row > W.rows - 3 then return "~", 0 end
  -- Land or water: blend the nearest traced letters smoothly, then
  -- add a little noise so shores wiggle instead of following the grid
  local high, land = landAt(col, row)
  land = land + (noise(col, row, 7, 1) - 0.5) * 0.5 + (noise(col, row, 3, 5) - 0.5) * 0.15
  local k = id(col, row)
  local water = waterAt[k]
  if water == 2 then land = math.min(land, 0.3) elseif water == 1 then land = math.min(land, 0.53) end
  if besideRoad[k] and not water and not gorgeAt[k] then land = math.max(land, besideRoad[k] == 1 and 0.6 or 0.53) end
  -- places and roads sit on top of whatever the land is there
  local place = placeAt[k]
  if place then return place, high end
  if roadAt[k] then return "=", high end
  if land < 0.5 then return "~", high end
  if gorgeAt[k] and gorgeAt[k] < 1.6 then return "k", high end   -- the gorge's rock walls
  for _, s in ipairs(data.rockyShores or {}) do            -- a wide shelf of bare rock
    if land < 0.8 and (col - s[1]) ^ 2 + (row - s[2]) ^ 2 < s[3] ^ 2 then return "k", high end
  end
  if land < 0.56 then return "b", high end                 -- the shore
  if isDune(math.floor((col - 1) / SCALE), math.floor((row - 1) / SCALE)) then
    return noise(col, row, 5, 6) > 0.75 and "g" or "b", high       -- dunes
  end
  for _, m in ipairs(data.marshes) do
    if (col - m[1]) ^ 2 + (row - m[2]) ^ 2 < (m[3] + (noise(col, row, 6, 4) - 0.5) * 6) ^ 2 and high < 2 then
      local n = noise(col, row, 4, 7)
      return n > 0.68 and "~" or (n > 0.35 and "r" or "g"), high                     -- pools and reeds
    end
  end
  -- up the mountains: woods, then bare rock, then the white tops
  local ragged = high + (noise(col, row, 5, 6) - 0.5) * 2.5
  if ragged > 11.5 then return "w", high end
  if ragged > 7.5 then return "k", high end
  local wet = noise(col, row, 17, 3)         -- leafy and damp, or open and dry
  if clearing[id(col, row)] == "wild" then return "g", high end                         -- open grass round a lighthouse
  if clearing[id(col, row)] then return fieldLot(col, row, wet, 0.8), high end         -- cleared land near people
  if woodsAround[id(col, row)] then return "t", high end                                -- the North Woods
  if high > 3.5 then return wet > 0.42 and "t" or "g", high end                          -- wooded hillsides, too steep to farm
  if noise(col, row, 30, 2) > 0.8 then return "m", high end                              -- a few rocky hills
  if wet > 0.62 then return "t", high end
  if wet < 0.5 then return fieldLot(col, row, wet, 0.5), high end
  return "g", high
end

-- For drawing (src/overworld.lua): a dice roll from 0 to 1 for a square, a
-- smooth one that changes slowly over "size" squares, and one for its field lot
function chunks.dice(col, row, salt) return hash(col, row, salt) end
function chunks.drift(col, row, size, salt) return noise(col, row, size, salt) end
function chunks.lotDice(col, row)
  local lc, lr = lotAt(col, row)
  return hash(lc + 512, lr + 512, 14)
end

-- ------------------------------------------------------------ chunks
-- Which chunk a square is in, and its key ("cx,cy")
local function chunkOf(col, row)
  return math.floor((col - 1) / N), math.floor((row - 1) / N)
end
local function key(cx, cy) return cx .. "," .. cy end     -- for saving
-- (chunks are kept in two-level tables, [cy][cx], so looking one up
-- never builds a new string: that keeps the handheld's memory calm)
local function get(t, cx, cy) local line = t[cy]; return line and line[cx] end
local function put(t, cx, cy, v)
  t[cy] = t[cy] or {}
  t[cy][cx] = v
end
local CHUNKS_X = math.floor(W.cols / N)
local CHUNKS_Y = math.floor(W.rows / N)

-- Make one chunk's land: N strings of N letters
local function load(cx, cy)
  local c = get(chunks.loaded, cx, cy)
  if c then return c end
  local letters, heights = {}, {}    -- one string of letters, and one of heights, per row
  local col0, row0 = 1 + cx * N, 1 + cy * N
  for r = 0, N - 1 do
    local line = {}
    local hl = {}
    for q = 0, N - 1 do
      local col, row = col0 + q, row0 + r
      local letter, high = makeLetter(col, row)
      line[q + 1] = letter
      local corner = placeCorner[id(col, row)]
      if corner then        -- a town or farm is flat: use the height of its top corner
        local cc, cr = corner % 4096, math.floor(corner / 4096)
        local _, chigh = makeLetter(cc, cr)
        hl[q + 1] = string.char(48 + math.floor(heightOf(cc, cr, letter, chigh) * 4 + 0.5))
      else
        hl[q + 1] = string.char(48 + math.floor(heightOf(col, row, letter, high) * 4 + 0.5))
      end
    end
    letters[r + 1] = table.concat(line)
    heights[r + 1] = table.concat(hl)
  end
  c = { letters = letters, heights = heights, cx = cx, cy = cy }
  put(chunks.loaded, cx, cy, c)
  chunks.count = chunks.count + 1
  chunks.made = chunks.made + 1
  return c
end

-- The letter at a square (loads its chunk if it isn't loaded yet)
function chunks.letter(col, row)
  if col < 1 or col > W.cols or row < 1 or row > W.rows then return "~" end
  local cx, cy = chunkOf(col, row)
  local c = get(chunks.loaded, cx, cy) or load(cx, cy)
  local q, r = col - cx * N, row - cy * N
  return c.letters[r]:sub(q, q)
end

-- How high a bridge's deck is over a gorge (levels), or nil if this square
-- isn't on a road at a gorge
function chunks.deck(col, row)
  local k = id(col, row)
  if gorgeAt[k] and gorgeAt[k] <= 2 and roadAt[k] then return gorgeRim[k] end
end
-- Is there a river under this square (a bridge over it)?
function chunks.overWater(col, row) return waterAt[id(col, row)] == 2 end

-- How high the ground is at a square, 0 to about 15
function chunks.height(col, row)
  if col < 1 or col > W.cols or row < 1 or row > W.rows then return 0 end
  local cx, cy = chunkOf(col, row)
  local c = get(chunks.loaded, cx, cy) or load(cx, cy)
  local q, r = col - cx * N, row - cy * N
  return (c.heights[r]:byte(q) - 48) / 4           -- kept in quarter levels, one character each
end

-- Keep the chunks around (col, row) loaded and let go of the far ones.
-- (A little slack, keep + 1, so walking back and forth over a chunk's edge
-- doesn't make and drop the same chunk over and over.)
-- New chunks are made at most two a frame, so crossing into a new row of
-- chunks never makes the game stutter. (Drawing only reaches about one
-- chunk away, and asks for a chunk right away if it's ever missing.)
function chunks.update(col, row)
  local cx, cy = chunkOf(col, row)
  local budget = 2
  for y = cy - W.keep, cy + W.keep do
    for x = cx - W.keep, cx + W.keep do
      if budget > 0 and x >= 0 and y >= 0 and x < CHUNKS_X and y < CHUNKS_Y
         and not get(chunks.loaded, x, y) then
        load(x, y)
        budget = budget - 1
      end
    end
  end
  for y, line in pairs(chunks.loaded) do
    for x in pairs(line) do
      if math.abs(x - cx) > W.keep + 1 or math.abs(y - cy) > W.keep + 1 then
        line[x] = nil
        chunks.count = chunks.count - 1
      end
    end
    if next(line) == nil then chunks.loaded[y] = nil end
  end
end

-- ------------------------------------------------------------ fog of war
-- Where she already knows her way: home and the main town, and W.known
-- squares round them (rounded at the corners)
local KNOWN = {}
for _, name in ipairs({ "base.farm", "base.village" }) do
  local b = data.places[name].block
  table.insert(KNOWN, { b.col, b.row, b.col + b.w - 1, b.row + b.h - 1 })
end

-- Has Thea seen this square?
function chunks.isSeen(col, row)
  local reach = W.known * W.known
  for i = 1, #KNOWN do
    local k = KNOWN[i]
    -- how far outside the block this square is, each way
    local dc = math.max(k[1] - col, 0, col - k[3])
    local dr = math.max(k[2] - row, 0, row - k[4])
    if dc * dc + dr * dr <= reach then return true end
  end
  local cx, cy = chunkOf(col, row)
  local s = get(chunks.seen, cx, cy)
  if not s then return false end
  return s[(row - 1 - cy * N) * N + (col - 1 - cx * N) + 1] == 1
end

-- goes up whenever a square comes out of the fog (src/overworld.lua redraws then)
chunks.seenVersion = 0
-- the squares that did, for the area map to take (it works out only those
-- again): col, row, col, row... all = true after loading a save
chunks.lifted = { all = true }
local function markSeen(col, row)
  if col < 1 or col > W.cols or row < 1 or row > W.rows then return end
  local cx, cy = chunkOf(col, row)
  local s = get(chunks.seen, cx, cy)
  if not s then
    s = {}
    for i = 1, N * N do s[i] = 0 end
    put(chunks.seen, cx, cy, s)
  end
  local i = (row - 1 - cy * N) * N + (col - 1 - cx * N) + 1
  if s[i] ~= 1 then
    s[i] = 1
    chunks.seenVersion = chunks.seenVersion + 1   -- the map's picture needs the new land
    local l = chunks.lifted
    l[#l + 1], l[#l + 2] = col, row
  end
end

-- Lift the fog in a circle around Thea's square
function chunks.reveal(col, row)
  local r = W.reveal
  for y = row - r, row + r do
    for x = col - r, col + r do
      if (x - col) ^ 2 + (y - row) ^ 2 <= r * r + r then markSeen(x, y) end
    end
  end
end

-- ------------------------------------------------------------ saving
-- Saved as text: one entry per chunk she's explored, each square one
-- character, packed 4 squares to a hex digit (64 digits a chunk).
local HEX = "0123456789abcdef"
function chunks.saveData()
  local out = {}
  for cy, line in pairs(chunks.seen) do
    for cx, s in pairs(line) do
      local digits = {}
      for i = 1, N * N, 4 do
        local v = s[i] * 8 + s[i + 1] * 4 + s[i + 2] * 2 + s[i + 3]
        digits[#digits + 1] = HEX:sub(v + 1, v + 1)
      end
      out[key(cx, cy)] = table.concat(digits)    -- saved as "cx,cy" = 64 hex digits
    end
  end
  return out
end

-- Older saves have none: only the county is known
function chunks.loadData(saved)
  chunks.seen = {}
  chunks.seenVersion = chunks.seenVersion + 1
  chunks.lifted = { all = true }
  for k, text in pairs(saved or {}) do
    local cx, cy = tostring(k):match("^(%-?%d+),(%-?%d+)$")
    if cx and type(text) == "string" and #text == N * N / 4 then
      local s = {}
      for i = 1, #text do
        local v = (HEX:find(text:sub(i, i), 1, true) or 1) - 1
        s[#s + 1] = math.floor(v / 8) % 2
        s[#s + 1] = math.floor(v / 4) % 2
        s[#s + 1] = math.floor(v / 2) % 2
        s[#s + 1] = v % 2
      end
      put(chunks.seen, tonumber(cx), tonumber(cy), s)
    end
  end
end

-- How many squares she's explored (for testing; not the ones she knew already)
function chunks.seenCount()
  local n = 0
  for _, line in pairs(chunks.seen) do
    for _, s in pairs(line) do for i = 1, #s do n = n + s[i] end end
  end
  return n
end

return chunks
