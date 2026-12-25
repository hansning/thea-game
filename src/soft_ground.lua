-- src/soft_ground.lua: one ground tile as a painted patch with a soft,
-- ragged edge (Hans, 2026-12-09: "what about transition between terrain
-- types?"). Used by the farm/town ground (src/world_draw.lua) and the area
-- map (src/overworld.lua).
--
-- A tile is a diamond on screen. Its middle is solid paint. If "fringe" is
-- on, the paint carries on past the diamond's edge and fades out, and how far
-- it reaches wobbles along the edge, so where grass meets a path or soil the
-- line is uneven, like brushwork, instead of a row of straight diamond edges.
-- The wobble comes from where the edge is in the world, so it never flickers
-- and two tiles never disagree about it.
--
-- The picture is one big repeating painting (pw x ph screen units per
-- repeat), placed by where each point sits on flat ground, so neighbouring
-- tiles of the same ground join into one painting.
--
-- Nothing is drawn here: emit(x, y, u, v, r, g, b, a) is called for each
-- corner of each triangle, and the caller collects them into a mesh.

local soft = {}

-- the diamond's corners from its middle, on flat ground: top, right, bottom, left
local FX = { 0, 16, 0, -16 }
local FY = { -8, 0, 8, 0 }
local STEPS = 3          -- points along each edge (more = a more ragged edge)
local ONES = { 1, 1, 1, 1 }

-- how far the fade reaches past the edge at a flat screen point: about 1.1
-- to 1.6 times the tile, wobbling smoothly
local function reach(x, y, wide)
  local w = 0.5 + 0.28 * math.sin(x * 0.19 + y * 0.41) + 0.22 * math.sin(x * 0.07 - y * 0.23 + 1.7)
  return 1 + (0.1 + 0.5 * w) * wide
end

-- scratch tables, reused so drawing doesn't make garbage for the handheld
local ix, iy, ih, il, ia = {}, {}, {}, {}, {}

-- sx, sy  = the tile's top point on flat ground (screen units)
-- up      = { top, right, bottom, left } how far each corner is raised (screen units)
-- lights  = { top, right, bottom, left } brightness at each corner, or nil
-- r, g, b = the tile's colour (1, 1, 1 = as painted)
-- pw, ph  = the size of one repeat of the painting, in screen units
-- fringe  = true to fade out past the edges (false: a plain, cheap diamond)
-- spread  = the whole tile this much bigger (a wild trail is 1.3), or nil
-- alphas  = { top, right, bottom, left } how solid each corner is (1 = solid), or nil
-- wide    = how far the fringe reaches (1 = normal; the area map uses more), or nil
-- Returns how many corners it emitted.
function soft.tile(emit, sx, sy, up, lights, r, g, b, pw, ph, fringe, spread, alphas, wide)
  local k = spread or 1
  wide = wide or 1
  local A = alphas or ONES
  local mx, my = sx, sy + 8                         -- the middle, on flat ground
  local l1, l2, l3, l4 = 1, 1, 1, 1
  if lights then l1, l2, l3, l4 = lights[1], lights[2], lights[3], lights[4] end
  if not fringe then
    -- two triangles: top-right-bottom and top-bottom-left. Written out in full, with nothing made
    -- on the way: most of the ground is these, and the handheld feels every one
    local x1, y1, x2, y2, x3, y3, x4, y4 = mx, my - 8 * k, mx + 16 * k, my, mx, my + 8 * k, mx - 16 * k, my
    local u1, v1, u3, v3 = x1 / pw, y1 / ph, x3 / pw, y3 / ph
    emit(x1, y1 - up[1], u1, v1, r * l1, g * l1, b * l1, A[1])
    emit(x2, y2 - up[2], x2 / pw, y2 / ph, r * l2, g * l2, b * l2, A[2])
    emit(x3, y3 - up[3], u3, v3, r * l3, g * l3, b * l3, A[3])
    emit(x1, y1 - up[1], u1, v1, r * l1, g * l1, b * l1, A[1])
    emit(x3, y3 - up[3], u3, v3, r * l3, g * l3, b * l3, A[3])
    emit(x4, y4 - up[4], x4 / pw, y4 / ph, r * l4, g * l4, b * l4, A[4])
    return 6
  end
  local L = { l1, l2, l3, l4 }
  -- the ring of points round the diamond's edge (STEPS per side)
  local n = 0
  for i = 1, 4 do
    local j = i % 4 + 1
    for s = 0, STEPS - 1 do
      local t = s / STEPS
      n = n + 1
      ix[n] = mx + (FX[i] + (FX[j] - FX[i]) * t) * k
      iy[n] = my + (FY[i] + (FY[j] - FY[i]) * t) * k
      ih[n] = up[i] + (up[j] - up[i]) * t
      il[n] = L[i] + (L[j] - L[i]) * t
      ia[n] = A[i] + (A[j] - A[i]) * t
    end
  end
  local mh = (up[1] + up[2] + up[3] + up[4]) / 4
  local ml = (l1 + l2 + l3 + l4) / 4
  local ma = (A[1] + A[2] + A[3] + A[4]) / 4
  -- the solid middle: four triangles, from the centre to each side (the
  -- sides are straight, so the ring's in-between points aren't needed here)
  for p = 1, n, STEPS do
    local q = (p + STEPS - 1) % n + 1
    emit(mx, my - mh, mx / pw, my / ph, r * ml, g * ml, b * ml, ma)
    emit(ix[p], iy[p] - ih[p], ix[p] / pw, iy[p] / ph, r * il[p], g * il[p], b * il[p], ia[p])
    emit(ix[q], iy[q] - ih[q], ix[q] / pw, iy[q] / ph, r * il[q], g * il[q], b * il[q], ia[q])
  end
  -- the fading fringe: each ring point pushed out from the middle by its own
  -- wobbly reach, see-through at the far end, kept at the tile's height there
  local function outer(p)
    local f = reach(ix[p], iy[p], wide)
    local ox, oy = mx + (ix[p] - mx) * f, my + (iy[p] - my) * f
    local h = ih[p] + (mh - ih[p]) * 0.5
    emit(ox, oy - h, ox / pw, oy / ph, r * il[p], g * il[p], b * il[p], 0)
  end
  local function inner(p)
    emit(ix[p], iy[p] - ih[p], ix[p] / pw, iy[p] / ph, r * il[p], g * il[p], b * il[p], ia[p])
  end
  for p = 1, n do
    local q = p % n + 1
    inner(p); inner(q); outer(q)
    inner(p); outer(q); outer(p)
  end
  return 4 * 3 + n * 6
end

-- the most corners one tile can emit (for sizing meshes)
soft.MAX = 4 * 3 + 4 * STEPS * 6

return soft
