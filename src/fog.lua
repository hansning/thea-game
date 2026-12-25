-- src/fog.lua: the fog of war over the area map, as white cloud (Hans,
-- 2026-12-24: white and cloudy instead of darkness, and it fades away).
--
-- How it works: a small picture with one pixel for each square of the map
-- round Thea says how thick the cloud is there (its see-through part). It's
-- stretched over the land with smooth filtering, so the cloud's edge is soft.
-- When she reveals a square, its pixel fades out over FADE seconds. Only that
-- little picture changes: the land under it is never worked out again for the
-- fade, which is what keeps it cheap on the handheld. The puffs that drift
-- along the edge are drawn on top (drawMist in src/overworld.lua).
--
-- The picture wraps round: square (col, row) is always pixel (col % SIZE,
-- row % SIZE), so as she walks only the squares coming in at the sides are
-- filled in.

local palette = require("data.palette")

local fog = {}

local SIZE = 128           -- pixels along the picture's side (more squares than ever show)
local FADE = 1.4           -- seconds for the cloud to clear from a square
local RATE = 1 / 20        -- the picture is sent to the screen at most this often (seconds)
local CELL = 3             -- squares along one piece of the cloth it's drawn on

local data, image, mesh
local cr, cg, cb           -- the cloud's colour
local near                 -- the squares filled in now: { c1, c2, r1, r2 }
local fading = {}          -- list of { col, row, thickness 0 to 1, seen version it waits for }
local fadingAt = {}        -- square number -> its place's entry in "fading"
local dirty, sentAt = false, 0

function fog.colour()
  -- between the palette's cream and pale lake blue: a white with a little sky in it
  local r, g, b = palette.get("cream")
  local r2, g2, b2 = palette.get("lake_light")
  return r + (r2 - r) * 0.3, g + (g2 - g) * 0.3, b + (b2 - b) * 0.3
end

local function set(col, row, thick)
  data:setPixel(col % SIZE, row % SIZE, cr, cg, cb, thick)
  dirty = true
end

-- Forget everything (a new or loaded game, or a new trip onto the map)
function fog.reset() near, fading, fadingAt = nil, {}, {} end

-- Fill in the squares within "reach" of (qc, qr) that aren't yet
function fog.follow(qc, qr, reach, isSeen)
  if not data then
    data = love.image.newImageData(SIZE, SIZE)
    cr, cg, cb = fog.colour()
  end
  reach = math.min(reach, SIZE / 2 - 2)
  local c1, c2, r1, r2 = qc - reach, qc + reach, qr - reach, qr + reach
  local was = near
  if was and was[1] == c1 and was[2] == c2 and was[3] == r1 and was[4] == r2 then return end
  for row = r1, r2 do
    local kept = was and row >= was[3] and row <= was[4]
    local col = c1
    while col <= c2 do
      if kept and col >= was[1] and col <= was[2] then
        col = was[2] + 1                       -- (these are filled in already)
      else
        local e = fadingAt[row * 4096 + col]
        set(col, row, e and e[3] or isSeen(col, row) and 0 or 1)
        col = col + 1
      end
    end
  end
  near = { c1, c2, r1, r2 }
end

-- A square has just been seen: its cloud clears once the land under it is
-- drawn (when the map's picture has caught up with "version")
function fog.lift(col, row, version)
  if not near or col < near[1] or col > near[2] or row < near[3] or row > near[4] then return end
  local k = row * 4096 + col
  if fadingAt[k] then return end
  local e = { col, row, 1, version }
  fading[#fading + 1], fadingAt[k] = e, e
end

-- drawn = the version of the map's picture that's on screen now
function fog.update(dt, drawn)
  local n = #fading
  if n == 0 then return end
  local step, kept = dt / FADE, 0
  for i = 1, n do
    local e = fading[i]
    if e[4] <= drawn then
      e[3] = math.max(0, e[3] - step)
      -- (eased, so it thins gently at the start and the end)
      set(e[1], e[2], e[3] * e[3] * (3 - 2 * e[3]))
    end
    if e[3] > 0 then
      kept = kept + 1
      fading[kept] = e
    else
      fadingAt[e[2] * 4096 + e[1]] = nil
    end
  end
  for i = n, kept + 1, -1 do fading[i] = nil end
end

-- How thick the cloud is on a square now (0 = clear), for the drifting puffs
function fog.thickness(col, row, isSeen)
  local e = fadingAt[row * 4096 + col]
  if e then return e[3] end
  return isSeen(col, row) and 0 or 1
end

function fog.fadingCount() return #fading end

-- Lay the cloth out: pieces CELL squares wide, only where there is cloud,
-- lifted with the hills so it lies on the land. liftAtCorner(col, row) = how
-- high a square's top corner is, in screen pixels; vx, vy, vw, vh = the part of
-- the screen to cover. Done when the view is put together.
local verts = {}
function fog.build(qc, qr, reach, liftAtCorner, isSeen, vx, vy, vw, vh)
  local n = 0
  local function corner(col, row)
    n = n + 1
    local v = verts[n]
    if not v then v = { 0, 0, 0, 0 }; verts[n] = v end
    v[1], v[2] = (col - row) * 16, (col + row - 2) * 8 - liftAtCorner(col, row)
    -- (pixel "col" covers the square from its top corner on)
    v[3], v[4] = col / SIZE, row / SIZE
  end
  local c0 = math.floor((qc - reach) / CELL) * CELL
  local r0 = math.floor((qr - reach) / CELL) * CELL
  for row = r0, qr + reach, CELL do
    for col = c0, qc + reach, CELL do
      -- any cloud on this piece, or right beside it?
      local some = false
      local x, y = (col - row) * 16, (col + row - 2) * 8 - liftAtCorner(col, row)
      local shows = x > vx - 16 * CELL and x < vx + vw + 16 * CELL and y > vy - 16 * CELL - 40 and y < vy + vh + 40
      for r = row - 1, shows and row + CELL or row - 2, 2 do
        for c = col - 1, col + CELL, 2 do
          if not some and (fadingAt[r * 4096 + c] or not isSeen(c, r)) then some = true end
        end
      end
      if some then
        corner(col, row); corner(col + CELL, row); corner(col + CELL, row + CELL)
        corner(col, row); corner(col + CELL, row + CELL); corner(col, row + CELL)
      end
    end
  end
  fog.count = n
  if n == 0 then return end
  if not mesh or mesh:getVertexCount() < n then
    if mesh then mesh:release() end
    mesh = love.graphics.newMesh(math.max(n, 1200) + 600, "triangles", "stream")
    if image then mesh:setTexture(image) end
  end
  for i = #verts, n + 1, -1 do verts[i] = nil end
  mesh:setVertices(verts)
  mesh:setDrawRange(1, n)
end

function fog.draw(now)
  if not data then return end
  if not image then
    image = love.graphics.newImage(data)
    image:setFilter("linear", "linear")
    image:setWrap("repeat", "repeat")
    if mesh then mesh:setTexture(image) end
    dirty, sentAt = false, now
  elseif dirty and now - sentAt >= RATE then
    image:replacePixels(data)
    dirty, sentAt = false, now
  end
  if mesh and (fog.count or 0) > 0 then
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(mesh)
  end
end

return fog
