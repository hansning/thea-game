-- src/chunks.lua: the big area map, a piece at a time.
--
-- The area map is 512 x 512 squares (data/overworld.lua "world"). Holding
-- every square at once would be wasteful on the handheld, so the map is cut
-- into chunks of 16 x 16 squares. Only the chunks around Thea are kept in
-- memory (5 x 5 of them); as she walks, new ones are made in front of her
-- and old ones behind her are let go. A chunk that's let go can always be
-- made again, exactly the same, because the land comes from a fixed seed.
--
-- The hand-made county (data/overworld.lua layout) sits inside this world.
-- Everything else is placeholder land: lake, shore, grass, woods, fields and
-- rocky hills, shaped by smooth "noise" (random-looking but repeatable).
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
-- A repeatable "random" number from 0 to 1 for a whole-number point. Plain
-- arithmetic only (no bit tricks), so it works the same everywhere,
-- including the browser version.
local M = 2147483647
local function hash(ix, iy, salt)
  local h = (ix * 73856093 + iy * 19349663 + (W.seed + salt) * 83492791) % M
  h = (h * 48271) % M
  h = (h * 48271 + 12345) % M
  return h / M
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

-- The county's hand-made squares
local layout = data.layout
local LROWS, LCOLS = #layout, #layout[1]

-- Make up the letter for one square outside the county.
--   ~ water   b shore   g grass   t woods   f fields   m rocky hills
local function makeLetter(col, row)
  -- the edge of the world is open water, so Thea can't walk off it
  if col < W.firstCol + 3 or col > W.lastCol - 3 or row < W.firstRow + 3 or row > W.lastRow - 3 then
    return "~"
  end
  -- the neck of land: the road east from the village to the mainland
  if col > LCOLS and col <= chunks.neckEnd and row >= 10 and row <= 12 then
    return row == 11 and "=" or "g"
  end
  -- how far from the county (in squares, roughly)
  local dx = math.max(0, 1 - col, col - LCOLS)
  local dy = math.max(0, 1 - row, row - LROWS)
  local far = math.sqrt(dx * dx + dy * dy)
  -- height: big soft hills plus smaller bumps. Close to the county it's
  -- held down (the lake around it); toward the far east, the mainland
  -- rises out of the water.
  local h = noise(col, row, 40, 1) * 0.65 + noise(col, row, 11, 2) * 0.35
  if far < W.lake then h = h - 0.45 * (1 - far / W.lake) end
  h = h + math.max(-0.12, math.min(0.12, (col - 90) / 400))
  if h < 0.45 then return "~" end
  if h < 0.48 then return "b" end
  if h > 0.78 then return "m" end
  local wet = noise(col, row, 17, 3)         -- leafy and damp, or open and dry
  if wet > 0.58 then return "t" end
  if wet < 0.3 and noise(col, row, 6, 4) > 0.55 then return "f" end
  return "g"
end

-- The neck runs east until it reaches the mainland: 8 dry squares in a row
-- (so it doesn't stop at a little islet)
chunks.neckEnd = 0
do
  local col, dry = W.neck, 0
  while col < W.lastCol - 4 and dry < 8 do
    dry = makeLetter(col, 11) == "~" and 0 or dry + 1
    col = col + 1
  end
  chunks.neckEnd = col - 8
end

-- ------------------------------------------------------------ chunks
-- Which chunk a square is in, and its key ("cx,cy")
local function chunkOf(col, row)
  return math.floor((col - W.firstCol) / N), math.floor((row - W.firstRow) / N)
end
local function key(cx, cy) return cx .. "," .. cy end     -- for saving
-- (chunks are kept in two-level tables, [cy][cx], so looking one up
-- never builds a new string: that keeps the handheld's memory calm)
local function get(t, cx, cy) local line = t[cy]; return line and line[cx] end
local function put(t, cx, cy, v)
  t[cy] = t[cy] or {}
  t[cy][cx] = v
end
local CHUNKS_X = math.floor((W.lastCol - W.firstCol + 1) / N)
local CHUNKS_Y = math.floor((W.lastRow - W.firstRow + 1) / N)

-- Make one chunk's land: N strings of N letters
local function load(cx, cy)
  local c = get(chunks.loaded, cx, cy)
  if c then return c end
  local letters = {}
  local col0, row0 = W.firstCol + cx * N, W.firstRow + cy * N
  for r = 0, N - 1 do
    local line = {}
    for q = 0, N - 1 do
      local col, row = col0 + q, row0 + r
      local hand = layout[row]
      if hand and col >= 1 and col <= LCOLS then
        line[q + 1] = hand:sub(col, col)       -- the county, as drawn by hand
      else
        line[q + 1] = makeLetter(col, row)
      end
    end
    letters[r + 1] = table.concat(line)
  end
  c = { letters = letters, cx = cx, cy = cy }
  put(chunks.loaded, cx, cy, c)
  chunks.count = chunks.count + 1
  chunks.made = chunks.made + 1
  return c
end

-- The letter at a square (loads its chunk if it isn't loaded yet)
function chunks.letter(col, row)
  if col < W.firstCol or col > W.lastCol or row < W.firstRow or row > W.lastRow then return "~" end
  local cx, cy = chunkOf(col, row)
  local c = get(chunks.loaded, cx, cy) or load(cx, cy)
  local q, r = col - W.firstCol - cx * N + 1, row - W.firstRow - cy * N + 1
  return c.letters[r]:sub(q, q)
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
-- Has Thea seen this square? The county is home: she knows it already.
function chunks.isSeen(col, row)
  if col >= 1 and col <= LCOLS and row >= 1 and row <= LROWS then return true end
  local cx, cy = chunkOf(col, row)
  local s = get(chunks.seen, cx, cy)
  if not s then return false end
  return s[(row - W.firstRow - cy * N) * N + (col - W.firstCol - cx * N) + 1] == 1
end

local function markSeen(col, row)
  if col < W.firstCol or col > W.lastCol or row < W.firstRow or row > W.lastRow then return end
  local cx, cy = chunkOf(col, row)
  local s = get(chunks.seen, cx, cy)
  if not s then
    s = {}
    for i = 1, N * N do s[i] = 0 end
    put(chunks.seen, cx, cy, s)
  end
  s[(row - W.firstRow - cy * N) * N + (col - W.firstCol - cx * N) + 1] = 1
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

-- How many squares she's seen outside the county (for testing)
function chunks.seenCount()
  local n = 0
  for _, line in pairs(chunks.seen) do
    for _, s in pairs(line) do for i = 1, #s do n = n + s[i] end end
  end
  return n
end

return chunks
