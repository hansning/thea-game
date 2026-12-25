-- src/second_step.lua: the hero's other step, walking and running.
-- Gemini painted one of each for every outfit (the same foot forward every time), so the walk limped:
-- step, together, the same step, together. This makes the others from pictures we already have, each
-- time something is put on (sprites.wear), so it works for every outfit, haircut and hat:
--   walking: the painted step's head, body and arms, on the open legs of the axe's wind-up
--   running: the painted run's, on the legs of "grip" (one foot planted, the other knee up)
-- They go in a third row: the other step from the front and from behind, then the other run.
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
      data:paste(data, newX, newTop - room, topX, top - room, FW, CUT + room)      -- (everything above the legs)
      if breathe then breathe() end
      for y = CUT, FH - 1 do
        for x = 0, FW - 1 do
          local r, g, b, a
          do
            r, g, b, a = 0, 0, 0, 0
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
function second.closeAnkles(data, room)
  local high = FH + room
  for row = 1, 3 do
    for _, col in ipairs(row == 3 and { 1, 2, 3, 4 } or { 1, 2, 3, 4, 5, 6, 8 }) do       -- (not crouching)
      local left, top = (col - 1) * FW, (row - 1) * high + room
      for x = left, left + FW - 1 do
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

-- An outfit's sheet description with the new row in it. A pose's pictures are all in one row, so the new ones
-- are known as the tenth and eleventh of the row they belong to (second.quads).
-- The walk is step, together, other step, together; the run is run, step, other run, other step.
function second.describe(def)
  local new = {}
  for k, v in pairs(def) do new[k] = v end
  new.size = { def.size[1], def.frame[2] * 3 }
  new.poses, new.hands = {}, {}
  for k, v in pairs(def.poses) do new.poses[k] = v end
  for row, side in ipairs({ "front", "back" }) do
    local walk, run = def.poses["walk_" .. side], def.poses["run_" .. side]
    new.poses["walk_" .. side] = { row = row, frames = { 2, 1, 10, 1 }, fps = walk.fps }
    if run then new.poses["run_" .. side] = { row = row, frames = { 3, 2, 11, 10 }, fps = run.fps } end
    new.hands[row] = {}
    for col, hand in pairs(def.hands[row]) do new.hands[row][col] = hand end
    new.hands[row][10], new.hands[row][11] = def.hands[row][2], def.hands[row][3]      -- (the same arms, so the same hands)
  end
  return new
end

-- Lets the new row's pictures be found as the tenth and eleventh of the front and back rows
function second.quads(quads)
  for row = 1, 2 do quads[row][10], quads[row][11] = quads[3][row], quads[3][row + 2] end
  return quads
end

return second
