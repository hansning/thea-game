-- src/wardrobe.lua: the clothes the hero owns and wears (data/outfits.lua), and
-- their skin tone and hair colour (data/looks.lua).
--
-- Putting an outfit on recolours the hero's painted sheets once (not every
-- frame): every pixel that is the shirt's pale blue gets the outfit's colour,
-- keeping its light and shade. Hair and skin are found with small masks
-- (tools/make_hero_masks.py). The apron, the tools and the water are left alone.
local outfits = require("data.outfits")
local heroes = require("data.heroes")
local sprites = require("src.sprites")
local looks = require("data.looks")

local wardrobe = {
  worn = outfits[1].id,     -- outfit ID being worn
  owned = {},               -- outfit ID -> true
}

local byId = {}
for _, o in ipairs(outfits) do byId[o.id] = o end
wardrobe.outfits = outfits
wardrobe.byId = byId

-- A skin tone or hair colour by ID; the painted one if the ID isn't known
function wardrobe.find(kind, id)
  for _, l in ipairs(looks[kind]) do if l.id == id then return l end end
  return looks[kind][1]
end

-- An outfit's own pictures for a hero, or nil if it's a recoloured shirt (or the
-- pictures aren't there: then they show in the plain shirt).
function wardrobe.sheetOf(outfitId, heroId)
  local o = byId[outfitId]
  local id = o and o.sheet and o.sheet[heroId]
  return id and sprites.hasPainted(id) and id or nil
end

-- The pictures the hero is wearing now, or nil for the usual ones
function wardrobe.sheet(heroId) return wardrobe.sheetOf(wardrobe.worn, heroId) end

-- The outfits a hero can wear. A new game starts in a shirt: shirtsOnly = true.
function wardrobe.outfitsFor(heroId, shirtsOnly)
  local list = {}
  for _, o in ipairs(outfits) do
    if not o.sheet or (o.sheet[heroId] and not shirtsOnly) then list[#list + 1] = o end
  end
  return list
end

function wardrobe.setLook(look)
  look = type(look) == "table" and look or {}
  wardrobe.look = { skin = wardrobe.find("skin", look.skin).id, hair = wardrobe.find("hair", look.hair).id }
end

-- shirt = the outfit ID they arrive in (nil = the first one)
function wardrobe.reset(shirt)
  wardrobe.worn = byId[shirt or ""] and shirt or outfits[1].id
  wardrobe.owned = { [outfits[1].id] = true, [wardrobe.worn] = true }
  wardrobe.setLook(nil)
end
wardrobe.reset()

-- ------------------------------------------------------------ colours
-- red, green, blue (0 to 1) -> hue (0 to 360), saturation, value
local function toHSV(r, g, b)
  local max, min = math.max(r, g, b), math.min(r, g, b)
  local d = max - min
  local h = 0
  if d > 0 then
    if max == r then h = 60 * (((g - b) / d) % 6)
    elseif max == g then h = 60 * ((b - r) / d + 2)
    else h = 60 * ((r - g) / d + 4) end
  end
  return h, max > 0 and d / max or 0, max
end

local function fromHSV(h, s, v)
  local c = v * s
  local x = c * (1 - math.abs((h / 60) % 2 - 1))
  local m = v - c
  local r, g, b
  if h < 60 then r, g, b = c, x, 0
  elseif h < 120 then r, g, b = x, c, 0
  elseif h < 180 then r, g, b = 0, c, x
  elseif h < 240 then r, g, b = 0, x, c
  elseif h < 300 then r, g, b = x, 0, c
  else r, g, b = c, 0, x end
  return r + m, g + m, b + m
end

-- Is this pixel the shirt? The painted shirt is a soft, greyish sky blue:
-- hue about 190-230, not very strong, not dark. (The watering can's grey
-- and the water drops fall outside this.)
local function isShirt(h, s, v, a)
  return a > 0.05 and h >= 180 and h <= 235 and s >= 0.08 and s <= 0.55 and v >= 0.3
end

-- The average colour of the hair and of the skin in each frame of a sheet, so a
-- picked colour comes out the same in every pose (the paintings vary a bit).
-- Returns a function (x, y) -> "hair" or "skin" and that frame's average, or nil.
local function partsOf(sheetId)
  local mask, picture, frame = sprites.heroMask(sheetId)
  if not mask then return nil end
  local sums, across = { hair = {}, skin = {} }, math.ceil(mask:getWidth() / frame[1])
  local function part(x, y)
    local hair, skin = mask:getPixel(x, y)
    local kind = hair > 0.5 and "hair" or skin > 0.5 and "skin"
    if kind then return kind, math.floor(y / frame[2]) * across + math.floor(x / frame[1]) end
  end
  for y = 0, mask:getHeight() - 1 do
    for x = 0, mask:getWidth() - 1 do
      local kind, n = part(x, y)
      if kind then
        local r, g, b, a = picture:getPixel(x, y)
        local sum = sums[kind][n] or { 0, 0, 0, 0 }
        sums[kind][n] = sum
        sum[1], sum[2], sum[3], sum[4] = sum[1] + r * a, sum[2] + g * a, sum[3] + b * a, sum[4] + a
      end
    end
  end
  return function(x, y)
    local kind, n = part(x, y)
    if kind then return kind, sums[kind][n] end
  end
end

-- One hair or skin pixel in its new colour, keeping the painting's light and shade
local function tint(kind, colour, average, r, g, b)
  local n = average[4]
  if kind == "skin" then      -- each channel on its own, so rosy cheeks stay rosy
    return math.min(1, r * colour[1] * n / average[1]), math.min(1, g * colour[2] * n / average[2]),
      math.min(1, b * colour[3] * n / average[3])
  end
  -- (never much brighter than the average: the soft edge against the face would sparkle)
  local light = math.min(1.25, (r + g + b) * n / (average[1] + average[2] + average[3]))
  return math.min(1, colour[1] * light), math.min(1, colour[2] * light), math.min(1, colour[3] * light)
end

-- Make a hero's sheets show an outfit, a skin tone and a hair colour.
-- onlyWalk = just the walking pictures (quick, while trying looks on).
function wardrobe.dress(heroId, outfitId, look, onlyWalk)
  local hero = heroes[heroId] or heroes.thea
  local outfit = byId[outfitId] or outfits[1]
  local colours = {
    skin = wardrobe.find("skin", look.skin).colour,
    hair = wardrobe.find("hair", look.hair).colour,
  }
  local sheets = onlyWalk and { hero.walk } or { hero.walk, hero.work, hero.water }
  sheets[#sheets + 1] = wardrobe.sheetOf(outfit.id, heroId)
  for _, sheetId in ipairs(sheets) do
    if not (outfit.hue or colours.skin or colours.hair) then
      sprites.recolourPainted(sheetId, nil)          -- back to the picture as painted
    else
      local partAt = (colours.skin or colours.hair) and partsOf(sheetId)
      sprites.recolourPainted(sheetId, function(x, y, r, g, b, a)
        if partAt then
          local kind, average = partAt(x, y)
          if kind then
            if not colours[kind] then return r, g, b, a end
            local nr, ng, nb = tint(kind, colours[kind], average, r, g, b)
            return nr, ng, nb, a
          end
        end
        if not outfit.hue then return r, g, b, a end
        local h, s, v = toHSV(r, g, b)
        if not isShirt(h, s, v, a) then return r, g, b, a end
        local nr, ng, nb = fromHSV(outfit.hue, math.min(1, s * (outfit.sat or 1)), v)
        return nr, ng, nb, a
      end)
    end
  end
end

-- Show what the hero owns and wears now
function wardrobe.apply(heroId)
  wardrobe.dress(heroId, wardrobe.worn, wardrobe.look)
end

-- Buy (money from src/market.lua) or put on an outfit you own.
-- Returns "worn", "bought", or nil and why ("money").
function wardrobe.choose(id, market, heroId)
  local o = byId[id]
  if not o then return nil end
  if not wardrobe.owned[id] then
    local cost = require("src.stats").shopPrice(o.price)
    if market.money < cost then return nil, "money" end
    market.money = market.money - cost
    wardrobe.owned[id] = true
    wardrobe.worn = id
    wardrobe.apply(heroId)
    return "bought"
  end
  wardrobe.worn = id
  wardrobe.apply(heroId)
  return "worn"
end

-- ------------------------------------------------------------ saving
-- Saved by outfit ID, never by list position.
function wardrobe.saveData()
  local owned = {}
  for id in pairs(wardrobe.owned) do table.insert(owned, id) end
  table.sort(owned)
  return { worn = wardrobe.worn, owned = owned, look = wardrobe.look }
end

function wardrobe.loadData(data)
  wardrobe.reset()
  if not data then return end                         -- an older save: the painted shirt
  for _, id in ipairs(data.owned or {}) do
    if byId[id] then wardrobe.owned[id] = true end   -- skip outfits that no longer exist
  end
  wardrobe.setLook(data.look)                         -- saves from before looks: as painted
  if data.worn and wardrobe.owned[data.worn] then wardrobe.worn = data.worn end
end

return wardrobe
