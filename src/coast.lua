-- src/coast.lua: soft, rounded outlines on the area map (src/overworld.lua).
--
-- The map is made of squares, but land doesn't end in squares (Hans,
-- 2026-12-24: "very tile like"). So each kind of thing that needs an outline
-- (land against water, ploughed fields, hay) gets a "mask": 1 on its own
-- squares, 0 everywhere else, blurred a little and blended smoothly in
-- between, with a slight wobble. Its outline is drawn where the mask passes
-- a half, which rounds off every corner, like a contour line on a real map.
--
-- All positions here are counted in squares: (0, 0) is the top corner of
-- square (1, 1), so square (col, row) covers col - 1 to col, row - 1 to row.
-- Everything is worked out once per square and kept by the map.

local coast = {}

local PARTS = 3         -- each square is looked at in PARTS x PARTS little pieces

-- A mask from a test: is(col, row) says whether a square belongs.
-- wobble = how far its outline wanders (0 = none)
function coast.mask(is, wobble)
  return { is = is, wobble = wobble or 0, kept = {} }      -- kept[square] = its blurred value
end

-- a square's own value, blurred with its neighbours (the middle counts most)
local function value(mask, col, row)
  local k = row * 4096 + col
  local v = mask.kept[k]
  if v then return v end
  v = 0
  for r = -1, 1 do
    for c = -1, 1 do
      if mask.is(col + c, row + r) then v = v + (c == 0 and 0.6 or 0.2) * (r == 0 and 0.6 or 0.2) end
    end
  end
  mask.kept[k] = v
  return v
end

-- The mask at any point: blended between the middles of the nearest four squares
local floor, sin = math.floor, math.sin
function coast.at(mask, x, y)
  local fx, fy = x + 0.5, y + 0.5
  local c, r = floor(fx), floor(fy)
  local tx, ty = fx - c, fy - r
  local a, b = value(mask, c, r), value(mask, c + 1, r)
  local d, e = value(mask, c, r + 1), value(mask, c + 1, r + 1)
  local top, bottom = a + (b - a) * tx, d + (e - d) * tx
  local v = top + (bottom - top) * ty
  -- (the wobble only moves the outline: far inside and far outside stay as they are)
  if mask.wobble > 0 and v > 0.02 and v < 0.98 then
    v = v + mask.wobble * (sin(x * 1.7 + y * 0.9) + sin(y * 2.3 - x * 1.1 + 2) + 0.7 * sin(x * 4.1 + y * 3.3)) * 4 * v * (1 - v)
  end
  return v
end

-- Is this square near an outline? Returns the smallest and largest values around it
function coast.range(mask, col, row)
  local lo, hi = 1, 0
  for r = -1, 1 do
    for c = -1, 1 do
      local v = value(mask, col + c, row + r)
      if v < lo then lo = v end
      if v > hi then hi = v end
    end
  end
  return lo, hi
end

-- Keep the part of a shape (a list of { x, y, v }) on one side of a level
local function cut(shape, level, above)
  local out, n = {}, #shape
  for i = 1, n do
    local p, q = shape[i], shape[i % n + 1]
    local pin, qin = p[3] >= level, q[3] >= level
    if not above then pin, qin = not pin, not qin end
    if pin then out[#out + 1] = p end
    if pin ~= qin then
      local t = (level - p[3]) / (q[3] - p[3])
      out[#out + 1] = { p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t, level }
    end
  end
  return out
end

-- The parts of square (col, row) where the mask lies between lo and hi, as
-- triangles: calls corner(x, y, value) three times for each. hi may be nil.
-- plain = from this value on, the inside looks the same all over, so a square
-- wholly past it is just two big triangles
local xs, ys, vs = {}, {}, {}                -- the little pieces' corners, reused
local at = { false, -1, -1 }                 -- whose they are
local function triangle(a, b, c, lo, hi, corner)
  local va, vb, vc = vs[a], vs[b], vs[c]
  if va < lo and vb < lo and vc < lo or hi and va > hi and vb > hi and vc > hi then return end
  if va >= lo and vb >= lo and vc >= lo and not (hi and (va > hi or vb > hi or vc > hi)) then
    corner(xs[a], ys[a], va); corner(xs[b], ys[b], vb); corner(xs[c], ys[c], vc)
    return
  end
  local shape = cut({ { xs[a], ys[a], va }, { xs[b], ys[b], vb }, { xs[c], ys[c], vc } }, lo, true)
  if hi and #shape > 2 then shape = cut(shape, hi, false) end
  for i = 2, #shape - 1 do
    local p, q, s = shape[1], shape[i], shape[i + 1]
    corner(p[1], p[2], p[3]); corner(q[1], q[2], q[3]); corner(s[1], s[2], s[3])
  end
end
function coast.fill(mask, col, row, lo, hi, plain, corner)
  local n = PARTS + 1
  if at[1] ~= mask or at[2] ~= col or at[3] ~= row then      -- (the shore asks twice: sand, then foam)
    at[1], at[2], at[3] = mask, col, row
    at.least, at.most = 9, -9
    for j = 0, PARTS do
      for i = 0, PARTS do
        local k = j * n + i
        xs[k], ys[k] = col - 1 + i / PARTS, row - 1 + j / PARTS
        local v = coast.at(mask, xs[k], ys[k])
        vs[k] = v
        if v < at.least then at.least = v end
        if v > at.most then at.most = v end
      end
    end
  end
  if at.most < lo or hi and at.least > hi then return end
  if plain and at.least >= plain then
    local a, b, c, d = 0, PARTS, PARTS * n, PARTS * n + PARTS
    triangle(a, b, d, lo, hi, corner)
    triangle(a, d, c, lo, hi, corner)
    return
  end
  for j = 0, PARTS - 1 do
    for i = 0, PARTS - 1 do
      local k = j * n + i
      triangle(k, k + 1, k + n + 1, lo, hi, corner)
      triangle(k, k + n + 1, k + n, lo, hi, corner)
    end
  end
end

return coast
