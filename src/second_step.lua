-- src/second_step.lua: the hero's other step.
-- Gemini painted one step for each outfit (the same foot forward every time), so the walk limped:
-- step, together, the same step, together. This makes the other one from pictures we already have,
-- each time something is put on (sprites.wear), so it works for every outfit, haircut and hat:
-- the painted step's head, body and arms, on the open legs of the axe's wind-up, drawn in a little.
-- Plain sums on a picture in memory, no drawing. Nothing here runs while she walks.

local second = {}

local FW, FH = 96, 100              -- one picture in the sheet (hats add room above it)
local STEP, WINDUP = 2, 4           -- their columns (tools/pack_hero_looks.py NAMES)
second.COLUMN = 10                  -- where the new pictures go: after the nine painted ones
local CUT = 58                      -- from this row down the legs are the wind-up's
local HANDS = 70                    -- and down to this one her hands hang beside them
local HIP = 9.5                     -- half as wide as the step's hips
local AT_HIP, AT_FOOT = 0.84, 0.8   -- how far the wide legs are drawn in, at the top and at the feet
-- the middle of the step's hips: from the front, from behind
local MIDDLE = { thea = { 48, 47.7 }, theo = { 47.4, 47 } }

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

-- data = the finished sheet (love ImageData), with an empty tenth column. hero = "thea" or "theo".
-- room = extra rows above each picture, for a hat.
function second.add(data, hero, room)
  local high = FH + room
  for row = 1, 2 do
    local top = (row - 1) * high + room            -- (rows are counted without the hat's room)
    local stepX, windX, newX = (STEP - 1) * FW, (WINDUP - 1) * FW, (second.COLUMN - 1) * FW
    local function step(x, y) return data:getPixel(stepX + x, top + y) end
    local function plain(x, y) return data:getPixel(windX + x, top + y) end
    local function mirrored(x, y) return data:getPixel(windX + FW - 1 - x, top + y) end
    -- she walks down the screen from the front and up it from behind: the foot on the right leads,
    -- so it's the lower one from the front and the higher one from behind
    local rightLower = lowest(plain, FW / 2, FW - 1) > lowest(plain, 0, FW / 2 - 1)
    local legs = rightLower == (row == 1) and plain or mirrored
    local from, to = hips(legs), MIDDLE[hero][row]
    local down = lowest(legs, 0, FW - 1) - lowest(step, 0, FW - 1)      -- both stand on the same row
    for y = -room, FH - 1 do
      for x = 0, FW - 1 do
        local r, g, b, a
        if y < CUT then
          r, g, b, a = step(x, y)
        else
          r, g, b, a = 0, 0, 0, 0
          if y + down < FH then
            local narrow = AT_HIP + (AT_FOOT - AT_HIP) * (y - CUT) / (FH - 3 - CUT)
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
          if y < HANDS and math.abs(x - to) > HIP then            -- her hands, over the legs
            local r1, g1, b1, a1 = step(x, y)
            if a1 > 0 then
              local under = a * (1 - a1)
              local all = a1 + under
              r, g, b, a = (r1 * a1 + r * under) / all, (g1 * a1 + g * under) / all, (b1 * a1 + b * under) / all, all
            end
          end
        end
        data:setPixel(newX + x, top + y, r, g, b, a)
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
  for row = 1, 2 do
    for _, col in ipairs({ 1, 2, 4, 5, 6, 8, second.COLUMN }) do       -- (not running or crouching)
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

-- An outfit's sheet description with the new column in it: the walk is step, together, other step, together
function second.describe(def)
  local new = {}
  for k, v in pairs(def) do new[k] = v end
  new.size = { second.COLUMN * FW, def.size[2] }
  new.poses, new.hands = {}, {}
  for k, v in pairs(def.poses) do new.poses[k] = v end
  for row, side in ipairs({ "front", "back" }) do
    new.poses["walk_" .. side] = { row = row, frames = { STEP, 1, second.COLUMN, 1 }, fps = def.poses["walk_" .. side].fps }
    new.hands[row] = {}
    for col, hand in pairs(def.hands[row]) do new.hands[row][col] = hand end
    new.hands[row][second.COLUMN] = def.hands[row][STEP]      -- (the same arms, so the same hand)
  end
  return new
end

return second
