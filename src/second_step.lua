-- src/second_step.lua: the hero's other step, walking and running.
-- Gemini painted one of each for every outfit (the same foot forward every time), so the walk limped:
-- step, together, the same step, together. This makes the others from pictures we already have, each
-- time something is put on (sprites.wear), so it works for every outfit, haircut and hat:
--   walking: the painted step's head, body and arms, on the open legs of the axe's wind-up
--   running: the painted run's, on the legs of "grip" (one foot planted, the other knee up)
-- They go in a third row: the other step from the front and from behind, then the other run. Then a fourth
-- row holds the whole walk, with arms that swing and a foot lifted between steps (second.swing).
-- Plain sums on a picture in memory, no drawing. Nothing here runs while she walks.

local second = {}

local FW, FH = 96, 100              -- one picture in the sheet (hats add room above it)
local CUT = 58                      -- from this row down the legs are another picture's
local HANDS = 70                    -- and down to this one her hands hang beside them
local HIP = 9.5                     -- half as wide as her hips
-- top, legs = the columns they come from (tools/pack_hero_looks.py NAMES); leads = pick the way round
-- that puts the leading foot on the right; hip, foot = how far the legs are drawn in, at the top and at
-- the feet; middle = where the middle of the top's hips is, from the front and from behind
local MADE = {
  { top = 2, legs = 4, leads = true, hip = 0.84, foot = 0.8,
    middle = { thea = { 48, 47.7 }, theo = { 47.4, 47 } } },
  { top = 3, legs = 8, hip = 0.92, foot = 0.92,
    middle = { thea = { 46.3, 46.5 }, theo = { 46.3, 46 } } },
}

-- The lowest row with something solid in it, between two columns
local function lowest(get, x0, x1)
  for y = FH - 1, CUT, -1 do
    for x = x0, x1 do
      local _, _, _, a = get(x, y)
      if a > 0.5 then return y end
    end
  end
  return CUT
end

-- The middle of the solid run round the body, just above the cut
local function hips(get)
  local sum, n = 0, 0
  for y = CUT - 4, CUT - 1 do
    local solid, count = {}, 0
    for x = 0, FW - 1 do
      local _, _, _, a = get(x, y)
      if a > 0.5 then count = count + 1; solid[count] = x end
    end
    if count > 0 then
      local mid = math.floor((count + 1) / 2)
      local from, to = mid, mid
      while solid[from - 1] == solid[from] - 1 do from = from - 1 end
      while solid[to + 1] == solid[to] + 1 do to = to + 1 end
      sum, n = sum + (solid[from] + solid[to]) / 2, n + 1
    end
  end
  return n > 0 and sum / n or FW / 2
end

-- data = the finished sheet (love ImageData), with an empty third row. hero = "thea" or "theo".
-- room = extra rows above each picture, for a hat. breathe = called between the parts (wardrobe.breathe), or nil.
function second.add(data, hero, room, breathe)
  local high = FH + room
  for n, made in ipairs(MADE) do
    for row = 1, 2 do
      local top = (row - 1) * high + room            -- (rows are counted without the hat's room)
      local topX, legsX, newX, newTop = (made.top - 1) * FW, (made.legs - 1) * FW, ((n - 1) * 2 + row - 1) * FW, 2 * high + room
      local function body(x, y) return data:getPixel(topX + x, top + y) end
      local function plain(x, y) return data:getPixel(legsX + x, top + y) end
      local function mirrored(x, y) return data:getPixel(legsX + FW - 1 - x, top + y) end
      local legs = plain
      if made.leads then
        -- she walks down the screen from the front and up it from behind: the foot on the right leads,
        -- so it's the lower one from the front and the higher one from behind
        local rightLower = lowest(plain, FW / 2, FW - 1) > lowest(plain, 0, FW / 2 - 1)
        if rightLower ~= (row == 1) then legs = mirrored end
      end
      local from, to = hips(legs), made.middle[hero][row]
      local down = lowest(legs, 0, FW - 1) - lowest(body, 0, FW - 1)      -- both stand on the same row
      data:paste(data, newX, newTop - room, topX, top - room, FW, CUT + room)      -- (copying a block is quick)
      if breathe then breathe() end
      for y = CUT, FH - 1 do
        for x = 0, FW - 1 do
          local r, g, b, a = 0, 0, 0, 0
          if y + down < FH then
            local narrow = made.hip + (made.foot - made.hip) * (y - CUT) / (FH - 3 - CUT)
            local at = from + (x - to) / narrow
            local left = math.floor(at)
            if left >= 0 and left < FW - 1 then      -- between two pixels: some of each
              local part = at - left
              local r1, g1, b1, a1 = legs(left, y + down)
              local r2, g2, b2, a2 = legs(left + 1, y + down)
              local w1, w2 = a1 * (1 - part), a2 * part
              a = w1 + w2
              if a > 0 then r, g, b = (r1 * w1 + r2 * w2) / a, (g1 * w1 + g2 * w2) / a, (b1 * w1 + b2 * w2) / a end
            end
          end
          if y < (made.leads and HANDS or CUT + 4) and math.abs(x - to) > HIP then      -- her hands, over the legs
            local r1, g1, b1, a1 = body(x, y)
            if a1 > 0 then
              local under = a * (1 - a1)
              local all = a1 + under
              r, g, b, a = (r1 * a1 + r * under) / all, (g1 * a1 + g * under) / all, (b1 * a1 + b * under) / all, all
            end
          end
          data:setPixel(newX + x, newTop + y, r, g, b, a)
        end
      end
    end
  end
end

-- Overalls and dresses were painted with taller boots than the ones worn with them, which left a
-- crack of a few pixels between cuff and boot. Draw the boot up to the cuff.
local ANKLES = { 74, 93 }           -- cuffs meet boots between these rows
local CRACK = 5                     -- the tallest crack: a bigger gap is really a gap
local KNEE = 54                     -- crouching, only the front leg, right of here: the rest is knees and hands
function second.closeAnkles(data, room)
  local high = FH + room
  for row = 1, 3 do
    for _, col in ipairs(row == 3 and { 1, 2, 3, 4 } or row == 1 and { 1, 2, 3, 4, 5, 6, 7, 8 } or { 1, 2, 3, 4, 5, 6, 8 }) do       -- (not crouching from behind)
      local left, top = (col - 1) * FW, (row - 1) * high + room
      for x = left + (col == 7 and row == 1 and KNEE or 0), left + FW - 1 do
        local crack                                -- the row where a crack may have started
        for y = ANKLES[1], ANKLES[2] do
          local _, _, _, a = data:getPixel(x, top + y)
          if a > 0.8 then
            if crack and y - crack <= CRACK then
              local r, g, b, solid = data:getPixel(x, top + math.min(y + 2, FH - 1))      -- (past the boot's dark rim)
              if solid > 0.8 then
                for fill = crack, y do data:setPixel(x, top + fill, r, g, b, 1) end
              end
            end
            crack = nil
          else
            local _, _, _, above = data:getPixel(x, top + y - 1)
            if above > 0.8 then crack = y end
          end
        end
      end
    end
  end
end

-- The walk's four pictures, with swinging arms and a lifted foot. Hans couldn't see left, right in it while
-- the arms hung still and both feet stayed on the ground between steps. They go in a fourth row: four from
-- the front, then four from behind. In each view the leading foot is the one on the right of the picture.
--   from = where the picture comes from (row, or nil for the view's own; column)
--   arms = how far each hand moves, left one first, in pixels right and down (from the front)
--   lift = which side's foot is off the ground: -1 left, 1 right
local WALK = {
  { col = 2, arms = { { -2, -3 }, { 2, 1 } } },                      -- the painted step, arms apart
  { col = 1, lift = 1 },                                             -- the back foot comes through
  { made = true, arms = { { 5, 1 }, { -4, -3 } } },                  -- the other step, arms crossing over
  { col = 1, lift = -1 },
}
local MID = 48                      -- the middle of her
local LIFT = 8                      -- how high a foot comes up
local ARM = { 34, 60, 66, 74 }      -- an arm moves from this row, fully from the 2nd to the 3rd, and not past the 4th

-- 0 before a, 1 after b, and smooth between
local function smooth(v, a, b)
  local t = math.max(0, math.min(1, (v - a) / (b - a)))
  return t * t * (3 - 2 * t)
end

-- Draws one picture again at another place, with each pixel of some rows fetched from a bit to the side:
-- moved(x, y) says how far things there have moved
local function bend(data, fromX, fromY, toX, toY, y0, y1, moved)
  for y = y0, y1 do
    for x = 8, FW - 9 do
      local mx, my = moved(x, y)
      if mx ~= 0 or my ~= 0 then
        local sx, sy = x - mx, y - my
        local r, g, b, a = 0, 0, 0, 0
        if sy < FH - 1 then
          local ix, iy = math.floor(sx), math.floor(sy)
          local px, py = sx - ix, sy - iy
          for n = 0, 3 do                              -- between four pixels: some of each
            local ox, oy = n % 2, math.floor(n / 2)
            local r1, g1, b1, a1 = data:getPixel(fromX + ix + ox, fromY + iy + oy)
            local w = a1 * (ox == 1 and px or 1 - px) * (oy == 1 and py or 1 - py)
            r, g, b, a = r + r1 * w, g + g1 * w, b + b1 * w, a + w
          end
          if a > 0 then r, g, b = r / a, g / a, b / a end
        end
        data:setPixel(toX + x, toY + y, r, g, b, a)
      end
    end
  end
end

-- Where the gap between her legs is, row by row, when she stands. (Above it, or under a long skirt, the
-- same as the row below.) The second list says which rows really have one.
local function gapsOf(data, fromX, fromY)
  local gaps, open, mid = {}, {}, MID
  for y = FH - 1, 56, -1 do
    local best, run = 0, 0
    for x = MID - 5, MID + 6 do
      local _, _, _, a = data:getPixel(fromX + x, fromY + y)
      run = a < 0.3 and run + 1 or 0
      if run > best then best, mid = run, x - (run - 1) / 2 end
    end
    gaps[y], open[y] = mid, best > 0
  end
  return gaps, open
end

-- How far a hand moves in picture n of the walk (side: -1 left, 1 right; row: 1 front, 2 behind)
local function swing(n, row, side)
  local arm = WALK[n].arms and WALK[n].arms[side < 0 and 1 or 2]
  if not arm then return 0, 0 end
  return arm[1], row == 1 and arm[2] or -arm[2]        -- (from behind, forward is up the screen)
end

-- Makes the fourth row, once the others are finished
function second.swing(data, room, breathe)
  local high = FH + room
  local toY = 3 * high + room
  for row = 1, 2 do
    for n, step in ipairs(WALK) do
      local fromX, fromY = ((step.made and row or step.col) - 1) * FW, ((step.made and 3 or row) - 1) * high + room
      local toX = ((row - 1) * 4 + n - 1) * FW
      if breathe then breathe() end
      data:paste(data, toX, toY - room, fromX, fromY - room, FW, high)
      if step.arms then
        bend(data, fromX, fromY, toX, toY, ARM[1], ARM[4], function(x, y)
          local side = x < MID and -1 or 1
          local low = smooth(y, 42, 52)                -- (further down the arm is clear of her: leave her hips alone)
          local much = smooth(math.abs(x - MID), 6 + 4 * low, 12 + 2 * low) * smooth(y, ARM[1], ARM[2]) * (1 - smooth(y, ARM[3], ARM[4]))
          local mx, my = swing(n, row, side)
          return mx * much, my * much
        end)
      else
        local gaps, open = gapsOf(data, fromX, fromY)
        bend(data, fromX, fromY, toX, toY, 60, FH - 1, function(x, y)
          local up = smooth(y, 58, 84)
          local mx, my = -step.lift * 2 * up, -LIFT * up      -- the lifted leg goes up, and in under her
          local row = math.min(FH - 1, math.floor(y - my))
          if not open[row] then                               -- one piece of cloth: bend it softly
            local much = smooth((x - gaps[row]) * step.lift, -1.5, 1.5)
            return mx * much, my * much
          end
          -- two legs: the one she stands on stays where it is, the other shows wherever that one isn't
          if (x - gaps[y]) * step.lift < 0 then
            local _, _, _, a = data:getPixel(fromX + x, fromY + y)
            if a > 0.05 then return 0, 0 end
          end
          if (x - mx - gaps[row]) * step.lift > 0.5 then return mx, my end
          return 0, -FH                                        -- nothing here (from outside the picture)
        end)
      end
    end
  end
end

-- An outfit's sheet description with the new rows in it. A pose's pictures are all in one row, so the new ones
-- are known as numbers 10 to 15 of the row they belong to (second.quads): the other step, the other run, then
-- the walk's four. The run is run, step, other run, other step.
function second.describe(def)
  local new = {}
  for k, v in pairs(def) do new[k] = v end
  new.size = { def.size[1], def.frame[2] * 4 }
  new.poses, new.hands = {}, {}
  for k, v in pairs(def.poses) do new.poses[k] = v end
  for row, side in ipairs({ "front", "back" }) do
    local walk, run = def.poses["walk_" .. side], def.poses["run_" .. side]
    new.poses["walk_" .. side] = { row = row, frames = { 12, 13, 14, 15 }, fps = walk.fps }
    if run then new.poses["run_" .. side] = { row = row, frames = { 3, 2, 11, 10 }, fps = run.fps } end
    new.hands[row] = {}
    for col, hand in pairs(def.hands[row]) do new.hands[row][col] = hand end
    new.hands[row][10], new.hands[row][11] = def.hands[row][2], def.hands[row][3]      -- (the same arms, so the same hands)
    for n, step in ipairs(WALK) do                     -- a hand that swings takes what it holds along
      local hand = {}
      for k, v in pairs(def.hands[row][step.col or 2]) do hand[k] = v end
      local mx, my = swing(n, row, hand[1] < MID and -1 or 1)
      hand[1], hand[2] = hand[1] + mx, hand[2] + my
      new.hands[row][11 + n] = hand
    end
  end
  return new
end

-- Lets the new rows' pictures be found as numbers 10 to 15 of the front and back rows
function second.quads(quads)
  for row = 1, 2 do
    quads[row][10], quads[row][11] = quads[3][row], quads[3][row + 2]
    for n = 1, 4 do quads[row][11 + n] = quads[4][(row - 1) * 4 + n] end
  end
  return quads
end

return second
