-- src/wardrobe.lua: the clothes the hero owns and wears (data/outfits.lua).
--
-- Putting an outfit on recolours the hero's painted sheets once (not every
-- frame): every pixel that is the shirt's pale blue gets the outfit's colour,
-- keeping its light and shade. Everything else (skin, hair, apron, the tools,
-- the water) is left alone.
local outfits = require("data.outfits")
local heroes = require("data.heroes")
local sprites = require("src.sprites")

local wardrobe = {
  worn = outfits[1].id,     -- outfit ID being worn
  owned = {},               -- outfit ID -> true
}

local byId = {}
for _, o in ipairs(outfits) do byId[o.id] = o end
wardrobe.outfits = outfits
wardrobe.byId = byId

function wardrobe.reset()
  wardrobe.worn = outfits[1].id
  wardrobe.owned = { [outfits[1].id] = true }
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

-- Make the hero's sheets show an outfit (any outfit, including the painted one)
function wardrobe.apply(heroId)
  local hero = heroes[heroId] or heroes.thea
  local outfit = byId[wardrobe.worn] or outfits[1]
  for _, sheetId in ipairs({ hero.walk, hero.work, hero.water }) do
    if not outfit.hue then
      sprites.recolourPainted(sheetId, nil)          -- back to the picture as painted
    else
      sprites.recolourPainted(sheetId, function(x, y, r, g, b, a)
        local h, s, v = toHSV(r, g, b)
        if not isShirt(h, s, v, a) then return r, g, b, a end
        local nr, ng, nb = fromHSV(outfit.hue, math.min(1, s * (outfit.sat or 1)), v)
        return nr, ng, nb, a
      end)
    end
  end
end

-- Buy (money from src/market.lua) or put on an outfit you own.
-- Returns "worn", "bought", or nil and why ("money").
function wardrobe.choose(id, market, heroId)
  local o = byId[id]
  if not o then return nil end
  if not wardrobe.owned[id] then
    if market.money < o.price then return nil, "money" end
    market.money = market.money - o.price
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
  return { worn = wardrobe.worn, owned = owned }
end

function wardrobe.loadData(data)
  wardrobe.reset()
  if not data then return end                         -- an older save: the painted shirt
  for _, id in ipairs(data.owned or {}) do
    if byId[id] then wardrobe.owned[id] = true end   -- skip outfits that no longer exist
  end
  if data.worn and wardrobe.owned[data.worn] then wardrobe.worn = data.worn end
end

return wardrobe
