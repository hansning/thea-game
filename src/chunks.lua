-- src/chunks.lua: the big area map, a piece at a time.
--
-- The area map is 512 x 512 squares (data/overworld.lua "world"). Holding
-- every square at once would be wasteful on the handheld, so the map is cut
-- into chunks of 16 x 16 squares. Only the chunks around Thea are kept in
-- memory (5 x 5 of them); as she walks, new ones are made in front of her
-- and old ones behind her are let go. A chunk that's let go can always be
-- made again, exactly the same, because the land comes from a fixed seed.
--
-- The shape comes from a rough sketch (data/overworld.lua): Prince Edward
-- County turned around. The detail is placeholder land: shores, grass,
-- woods, fields, marsh and rocky hills, shaped by smooth "noise"
-- (random-looking but repeatable). Each square also has a height, 0 to 6:
-- low by the water, rising inland, with a steep limestone ridge.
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

-- The sketch of the land's shape (one letter per 8 x 8 squares)
local sketch, SCALE = data.sketch, data.sketchScale
local function sketchAt(cx, cy)
  local line = sketch[cy + 1]
  if not line or cx < 0 or cx >= #line then return "." end
  return line:sub(cx + 1, cx + 1)
end
-- How much a sketch letter counts as land (0 = lake, 1 = land)
local function landOf(ch) return ch == "." and 0 or 1 end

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
  if p.letter ~= "O" and p.letter ~= "H" and p.letter ~= "N" then
    for row = b.row - CLEAR, b.row + b.h - 1 + CLEAR do
      for col = b.col - CLEAR, b.col + b.w - 1 + CLEAR do clearing[id(col, row)] = true end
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
-- Bays and rivers drawn on top of the sketch (data/overworld.lua waters):
-- each is a line of points { col, row, width }, and every square within that
-- width of the line is water (2), with a strip of shore around it (1).
local waterAt = {}
local nearWater = {}     -- how far from a bay or river a square is (up to 8 squares), so the land eases down to it
for _, w in ipairs(data.waters or {}) do
  for k = 1, #w - 1 do
    local a, b = w[k], w[k + 1]
    local reach = math.max(a[3], b[3]) + 9
    for row = math.floor(math.min(a[2], b[2]) - reach), math.ceil(math.max(a[2], b[2]) + reach) do
      for col = math.floor(math.min(a[1], b[1]) - reach), math.ceil(math.max(a[1], b[1]) + reach) do
        -- how far along the line this square is (t), and how far from it (d)
        local dx, dy = b[1] - a[1], b[2] - a[2]
        local t = math.max(0, math.min(1, ((col - a[1]) * dx + (row - a[2]) * dy) / (dx * dx + dy * dy)))
        local d = math.sqrt((col - a[1] - dx * t) ^ 2 + (row - a[2] - dy * t) ^ 2)
        local width = a[3] + (b[3] - a[3]) * t
        local k2 = id(col, row)
        if d <= width then waterAt[k2] = 2
        elseif d <= width + 1.3 and not waterAt[k2] then waterAt[k2] = 1 end
        if d - width < (nearWater[k2] or 8) then nearWater[k2] = math.max(0, d - width) end
      end
    end
  end
end

-- How high a square is, 0 (lake level) to 4. Land rises gently away from
-- the shore, rolls a little, and there's one steep ridge (like the cliff at
-- Lake on the Mountain) along a line in the sketch (data/overworld.lua ridge).
local RIDGE = data.ridge
local function heightOf(col, row, land, letter)
  if letter == "~" or letter == "b" or letter == "r" then return 0 end
  if letter == "=" and land <= 0.6 then return 1 end         -- a bridge, just above the water
  -- gentle swells (big noise) plus the odd steep knoll (small noise)
  local h = (land - 0.56) * 8 + (noise(col, row, 24, 8) - 0.5) * 4 + (noise(col, row, 9, 9) - 0.5) * 1.5
  if RIDGE then
    -- distance from the ridge line; on its high side the land steps up
    local ax, ay, bx, by = RIDGE[1], RIDGE[2], RIDGE[3], RIDGE[4]
    local dx, dy = bx - ax, by - ay
    local t = math.max(0, math.min(1, ((col - ax) * dx + (row - ay) * dy) / (dx * dx + dy * dy)))
    local px, py = ax + dx * t, ay + dy * t
    local d = math.sqrt((col - px) ^ 2 + (row - py) ^ 2)
    local side = (col - ax) * dy - (row - ay) * dx        -- which side of the line
    -- (a steep but smooth rise over a few squares, fading out at its far
    -- side and at the ends of the line, so it rolls instead of stepping)
    if side > 0 then
      local rise = math.min(1, d / 3) * math.max(0, math.min(1, (44 - d) / 8))
      local ends = math.max(0, math.min(1, t * 12, (1 - t) * 12))
      h = h + 3 * rise * ends
    end
  end
  -- near a bay or river the land eases gently down to the water
  local near = nearWater[id(col, row)]
  if near then h = math.min(h, near * 0.45) end
  -- (in quarter levels, not whole ones: whole levels made the land look terraced)
  return math.max(1, math.min(6, h + 1))
end

-- Farmland comes in lots, like the County's own concession lots: neat
-- rectangles LOT_W x LOT_H squares, with a strip of grass (a hedgerow or
-- lane) between them, so fields read as plots from far above (Hans,
-- 2026-12-09). Each lot is ploughed ("f"), hay or pasture ("h"), or left as
-- grass. share = how many lots are farmed (more near towns and farms).
local LOT_W, LOT_H = 5, 4
local function fieldLot(col, row, wet, share)
  local lc, lr = math.floor(col / LOT_W), math.floor(row / LOT_H)
  if col % LOT_W == 0 or row % LOT_H == 0 then return "g" end     -- the hedgerow between lots
  local h = ((lc * 92821 + lr * 68917) % 1000) / 1000              -- one dice roll per lot
  if h > share + (0.45 - wet) then return "g" end
  return (h * 7) % 1 < 0.5 and "f" or "h"
end

-- Make up the letter for one square.
--   ~ water   b shore   g grass   t woods   f ploughed fields   h hay and pasture
--   m rocky hills   r marsh
local function makeLetter(col, row)  -- returns the letter, and how much it's land
  -- the edge of the world is open water, so Thea can't walk off it
  if col < 4 or col > W.cols - 3 or row < 4 or row > W.rows - 3 then return "~", 0 end
  -- Land or water: blend the four nearest sketch letters smoothly, then
  -- add a little noise so shores wiggle instead of following the grid
  local fx, fy = (col - 0.5) / SCALE - 0.5, (row - 0.5) / SCALE - 0.5
  local ix, iy = math.floor(fx), math.floor(fy)
  local tx, ty = fx - ix, fy - iy
  local top = landOf(sketchAt(ix, iy)) * (1 - tx) + landOf(sketchAt(ix + 1, iy)) * tx
  local bottom = landOf(sketchAt(ix, iy + 1)) * (1 - tx) + landOf(sketchAt(ix + 1, iy + 1)) * tx
  local land = top * (1 - ty) + bottom * ty
  land = land + (noise(col, row, 7, 1) - 0.5) * 0.5 + (noise(col, row, 3, 5) - 0.5) * 0.15
  local water = waterAt[id(col, row)]
  if water == 2 then land = math.min(land, 0.3) elseif water == 1 then land = math.min(land, 0.53) end
  -- places and roads sit on top of whatever the land is there
  local place = placeAt[id(col, row)]
  if place then return place, math.max(land, 0.6) end
  if roadAt[id(col, row)] then return "=", math.max(land, 0.6) end
  if land < 0.5 then return "~", land end
  if land < 0.56 then return "b", land end                 -- the shore
  local kind = sketchAt(math.floor((col - 1) / SCALE), math.floor((row - 1) / SCALE))
  if kind == "S" then return noise(col, row, 5, 6) > 0.75 and "g" or "b", land end       -- dunes
  if kind == "M" then
    local n = noise(col, row, 4, 7)
    return n > 0.68 and "~" or (n > 0.35 and "r" or "g"), land                     -- pools and reeds
  end
  local wet = noise(col, row, 17, 3)         -- leafy and damp, or open and dry
  if clearing[id(col, row)] then return fieldLot(col, row, wet, 0.8), land end         -- cleared land near people
  if woodsAround[id(col, row)] then return "t", land end                                -- the North Woods
  if kind == "T" then return wet > 0.25 and "t" or "g", land end                         -- the big woods
  if noise(col, row, 30, 2) > 0.8 then return "m", land end                              -- a few rocky hills
  if wet > 0.7 then return "t", land end
  if wet < 0.5 then return fieldLot(col, row, wet, 0.5), land end
  return "g", land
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
      local letter, land = makeLetter(col, row)
      line[q + 1] = letter
      local corner = placeCorner[id(col, row)]
      if corner then        -- a town or farm is flat: use the height of its top corner
        local cc, cr = corner % 4096, math.floor(corner / 4096)
        local _, cland = makeLetter(cc, cr)
        hl[q + 1] = string.char(48 + math.floor(heightOf(cc, cr, cland, letter) * 4 + 0.5))
      else
        hl[q + 1] = string.char(48 + math.floor(heightOf(col, row, land, letter) * 4 + 0.5))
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

-- How high the ground is at a square, 0 to 6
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
