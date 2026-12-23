-- src/place_plan.lua: draws a big place's ground from a short list of steps, so a
-- 6 acre farm (Hans, 2026-12-23: the farms should be about as big as Thea's)
-- doesn't need ninety long lines of letters in data/places.lua.
--
-- plan = { w = tiles wide, h = tiles deep, wild = 3, steps... }. It starts as yard grass, with a
-- wild rim of tall grass and trees that many tiles deep on every side but the road's (and not
-- on the south side with shore = true, where the lake is). Then each step paints a rectangle
-- over what's there, later ones on top:
--   { "v", col, row, w, h }            the letter to paint (data/places.lua lists them)
--   down = 3                           only every third row (vine rows)
--   across = 4                         only every fourth column (orchard trees)
--   chance = 0.2                       only here and there, about one tile in five
--   edge = true                        only round the outside (a fence)
--   line = { { col, row }, ... }, wide = 2   instead of a rectangle: a path from point to point
--   on = "a"                           only over these letters
local plan = {}

-- "Here and there", but always the same tiles: 0 to 1 from a tile's spot.
-- (Never random: the woods mustn't move between two visits.)
local function speck(col, row)
  local n = math.sin(col * 12.9898 + row * 78.233) * 43758.5453
  return n - math.floor(n)
end

-- The place's ground, as a list of rows of letters
function plan.rows(p)
  local grid = {}
  for row = 1, p.h do
    grid[row] = {}
    for col = 1, p.w do
      local wild = row <= p.wild or col > p.w - p.wild or (not p.shore and row > p.h - p.wild)
      grid[row][col] = not wild and "l" or speck(col, row) < 0.25 and "t" or "a"
    end
  end
  for i, s in ipairs(p) do
   if s.line then
    local r = (s.wide or 2) / 2
    for n = 2, #s.line do
      local a, b = s.line[n - 1], s.line[n]
      local steps = math.max(math.abs(b[1] - a[1]), math.abs(b[2] - a[2]), 1) * 2
      for k = 0, steps do                     -- (walk along it, painting a round dab at each half tile)
        local x, y = a[1] + (b[1] - a[1]) * k / steps, a[2] + (b[2] - a[2]) * k / steps
        for row = math.max(1, math.ceil(y - r)), math.min(p.h, math.floor(y + r)) do
          for col = math.max(1, math.ceil(x - r)), math.min(p.w, math.floor(x + r)) do
            if (col - x) ^ 2 + (row - y) ^ 2 <= r * r + 0.3 and (not s.on or s.on:find(grid[row][col], 1, true)) then
              grid[row][col] = s[1]
            end
          end
        end
      end
    end
   else
    local letter, c1, r1, w, h = s[1], s[2], s[3], s[4] or 1, s[5] or 1
    assert(c1 >= 1 and r1 >= 1 and c1 + w - 1 <= p.w and r1 + h - 1 <= p.h,
      "plan step " .. i .. " (" .. letter .. ") goes off the edge of the place")
    for row = r1, r1 + h - 1, s.down or 1 do
      for col = c1, c1 + w - 1, s.across or 1 do
        local rim = row == r1 or row == r1 + h - 1 or col == c1 or col == c1 + w - 1
        if (not s.edge or rim) and (not s.on or s.on:find(grid[row][col], 1, true))
          and (not s.chance or speck(col, row) < s.chance) then
          grid[row][col] = letter
        end
      end
    end
   end
  end
  for row = 1, p.h do grid[row] = table.concat(grid[row]) end
  return grid
end

return plan
