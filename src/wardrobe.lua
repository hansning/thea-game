-- src/wardrobe.lua: the clothes the hero owns and wears (data/outfits.lua), and
-- their skin tone and hair colour (data/looks.lua).
--
-- What they wear is a table: { top, bottom, shoes, hat, extra, neck, face, full } -> outfit ID.
-- full = one-piece clothes, worn instead of the top and bottom (which are
-- remembered, and come back when it's taken off).
--
-- Putting something on lays the pieces over each other once (sprites.wear), not
-- every frame. On the way, a shirt's pale blue can turn another colour, and hair and
-- skin can too (small masks say where: tools/make_hero_masks.py, tools/cut_clothes.py).
local outfits = require("data.outfits")
local sprites = require("src.sprites")
local looks = require("data.looks")

local wardrobe = {
  worn = {},                -- slot -> outfit ID being worn
  owned = {},               -- outfit ID -> true
  outfits = outfits, slots = outfits.slots,
}

local byId, start = {}, {}
for _, o in ipairs(outfits) do
  byId[o.id] = o
  if o.start then start[o.slot] = o.id end
end
wardrobe.byId, wardrobe.start = byId, start

local function copy(t) local c = {}; for k, v in pairs(t) do c[k] = v end; return c end

-- A skin tone or hair colour by ID; the painted one if the ID isn't known
function wardrobe.find(kind, id)
  for _, l in ipairs(looks[kind]) do if l.id == id then return l end end
  return looks[kind][1]
end

function wardrobe.fits(o, heroId)
  return o.hat ~= nil or o.pin ~= nil or (o.piece or o.sheet)[heroId] ~= nil
end

-- Which heading it's shown under: glasses and scarves have a place of their own on the
-- hero, so they go with an apron, but they're all accessories
function wardrobe.tabOf(o) return o.tab or o.slot end

-- The clothes a hero can wear; just one heading's if it's given
function wardrobe.clothesFor(heroId, slot)
  local list = {}
  for _, o in ipairs(outfits) do
    if wardrobe.fits(o, heroId) and (not slot or wardrobe.tabOf(o) == slot) then list[#list + 1] = o end
  end
  return list
end

-- The shirts a new game can start in (the same shirt, in every colour)
function wardrobe.shirts()
  local list = {}
  for _, o in ipairs(outfits) do if o.swatch then list[#list + 1] = o end end
  return list
end

function wardrobe.setLook(look)
  look = type(look) == "table" and look or {}
  wardrobe.look = { skin = wardrobe.find("skin", look.skin).id, hair = wardrobe.find("hair", look.hair).id,
                    style = wardrobe.find("style", look.style).id }
end

-- The haircuts a hero can have (data/looks.lua)
function wardrobe.stylesFor(heroId)
  local list = {}
  for _, s in ipairs(looks.style) do if s[heroId] then list[#list + 1] = s end end
  return list
end

-- The haircut this look gives a hero (the painted one, if it's only for the other hero)
function wardrobe.styleOf(look, heroId)
  local s = wardrobe.find("style", look.style)
  return s[heroId] and s or looks.style[1]
end

-- shirt = the outfit ID they arrive in (nil = the first one)
function wardrobe.reset(shirt)
  wardrobe.worn, wardrobe.owned = copy(start), {}
  for _, o in ipairs(outfits) do if o.start or o.free then wardrobe.owned[o.id] = true end end
  if byId[shirt or ""] then wardrobe.worn.top, wardrobe.owned[shirt] = shirt, true end
  wardrobe.setLook(nil)
end
wardrobe.reset()

-- Hats and accessories can come off, and leave nothing in their place
function wardrobe.comesOff(o) return o.slot == "hat" or wardrobe.tabOf(o) == "extra" end

-- What they'd have on after putting this on. A hat or an accessory that's on already comes off.
function wardrobe.with(worn, id)
  local o, new = byId[id], copy(worn)
  if wardrobe.comesOff(o) and worn[o.slot] == id then new[o.slot] = nil; return new end
  if o.slot == "top" or o.slot == "bottom" then new.full = nil end
  new[o.slot] = id
  return new
end

-- Is it on now? (Not the top and bottom under one-piece clothes.)
function wardrobe.isOn(id)
  local o = byId[id]
  return wardrobe.worn[o.slot] == id and not (wardrobe.worn.full and (o.slot == "top" or o.slot == "bottom"))
end

-- What a hero really shows of this: what doesn't fit them is changed for what they arrived in.
-- Returns the outfits from the bottom layer up, and whose hands they have.
local function dressedIn(worn, heroId)
  local function piece(slot)
    local o = byId[worn[slot] or ""]
    if o and wardrobe.fits(o, heroId) then return o end
    return slot ~= "extra" and slot ~= "full" and byId[start[slot] or ""] or nil
  end
  local full = piece("full")
  local list = {}
  -- (a place with nothing in it adds nothing)
  local function add(slot) list[#list + 1] = piece(slot) end
  local function finish(hands)
    add("neck"); add("face"); add("hat")
    return list, hands
  end
  if full and full.sheet then list[1] = full; return finish(full.sheet[heroId]) end
  local body = full or piece("top")
  add("shoes")
  if not full then add("bottom") end
  list[#list + 1] = body
  add("extra")
  return finish(body.hands)
end
wardrobe.dressedIn = dressedIn

-- The pictures the hero is wearing now, or nil for the usual ones
function wardrobe.sheet() return sprites.hasPainted("base.worn") and "base.worn" or nil end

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

local recolour = require("src.recolour")

-- Dress a hero in this: what they wear, a skin tone and a hair colour. For trying
-- things on too: it changes the pictures, not what's worn.
function wardrobe.dress(heroId, worn, look)
  if not require("data.heroes")[heroId] then heroId = "thea" end
  local colours = {
    skin = wardrobe.find("skin", look.skin).colour,
    hair = wardrobe.find("hair", look.hair).colour,
  }
  local list, hands = dressedIn(worn, heroId)
  local lookId = "base.look_" .. heroId .. "_" .. hands
  local frame = require("data.painted").sheets[lookId].frame      -- the size of one picture
  local layers = {}
  -- a new haircut is a layer too, between the clothes and what goes on the head and neck. (Some clothes have their
  -- own headdress painted on: the hair stays as painted with those.)
  local style = wardrobe.styleOf(look, heroId).file
  for _, o in ipairs(list) do if o.ownHair then style = nil end end
  if style then
    local at = #list + 1
    while list[at - 1].hat or list[at - 1].pin do at = at - 1 end
    table.insert(list, at, { haircut = heroId .. "_" .. style })
  end
  local spots = require("data.head_spots")[heroId .. "_" .. hands]
  for _, o in ipairs(list) do
    local file = o.haircut and "hair/" .. o.haircut
      or o.hat and "hats/" .. heroId .. "_" .. (style and style .. "_" or "") .. o.hat
    if file then                      -- first take away the old hair, or what would stick out over the hat
      layers[#layers + 1] = { file = file .. "_cut.png", tall = o.hat ~= nil, cut = true, spots = spots }
    end
    local layer = { tall = o.hat ~= nil, spots = (file or o.pin) and spots, file = file and file .. ".png"
      or o.pin and "extras/" .. heroId .. "_" .. o.pin .. ".png"
      or o.sheet and "looks/" .. heroId .. "_" .. o.sheet[heroId] .. ".png"
      or "clothes/" .. heroId .. "_" .. o.piece[heroId] .. ".png" }
    local marked
    if not o.hat and not o.pin and (colours.skin or colours.hair) then
      local mask, picture = sprites.heroMask(layer.file)
      local with = (style and not o.haircut) and { skin = colours.skin } or colours   -- (the old hair is gone)
      marked = mask and recolour.mapper({ "hair", "skin" }, with, mask, picture, frame)
    end
    if o.hue or marked then
      layer.recolour = function(x, y, r, g, b, a)
        if marked then
          local nr, ng, nb, alpha = marked(x, y, r, g, b, a)
          if nr then return nr, ng, nb, alpha end
        end
        if not o.hue then return r, g, b, a end
        local h, s, v = toHSV(r, g, b)
        if not isShirt(h, s, v, a) then return r, g, b, a end
        local nr, ng, nb = fromHSV(o.hue, math.min(1, s * (o.sat or 1)), v)
        return nr, ng, nb, a
      end
    end
    layers[#layers + 1] = layer
  end
  sprites.wear(lookId, layers)
end

-- Dress the hero in what's worn now
function wardrobe.apply(heroId)
  wardrobe.dress(heroId or "thea", wardrobe.worn, wardrobe.look)
end

-- Buy (money from src/market.lua) or put on something you own.
-- Returns "worn", "off", "bought", or nil and why ("money").
function wardrobe.choose(id, market, heroId)
  local o = byId[id]
  if not o then return nil end
  local result = "worn"
  if not wardrobe.owned[id] then
    local cost = require("src.stats").shopPrice(o.price)
    if market.money < cost then return nil, "money" end
    market.money = market.money - cost
    wardrobe.owned[id] = true
    result = "bought"
  end
  wardrobe.worn = wardrobe.with(wardrobe.worn, id)
  if wardrobe.comesOff(o) and not wardrobe.worn[o.slot] then result = "off" end
  wardrobe.apply(heroId)
  return result
end

-- ------------------------------------------------------------ saving
-- Saved by outfit ID, never by list position.
function wardrobe.saveData()
  local owned = {}
  for id in pairs(wardrobe.owned) do table.insert(owned, id) end
  table.sort(owned)
  return { worn = copy(wardrobe.worn), owned = owned, look = wardrobe.look }
end

-- What an ID in a save means now: outfits sold before version 23 came as a whole
local function meaning(id)
  if outfits.retired[id] then return outfits.retired[id] end
  return byId[id] and { id } or {}                      -- (nothing, if it no longer exists)
end

function wardrobe.loadData(data)
  wardrobe.reset()
  if not data then return end                           -- an older save: the painted shirt
  for _, saved in ipairs(data.owned or {}) do
    for _, id in ipairs(meaning(saved)) do wardrobe.owned[id] = true end
  end
  wardrobe.setLook(data.look)                           -- saves from before looks: as painted
  if type(data.worn) == "string" then                   -- up to version 22: one whole outfit
    for _, id in ipairs(meaning(data.worn)) do
      if wardrobe.owned[id] then wardrobe.worn = wardrobe.with(wardrobe.worn, id) end
    end
    -- (only the recoloured shirts were painted with the apron on)
    if not (byId[data.worn] and byId[data.worn].swatch) then wardrobe.worn.extra = nil end
  elseif type(data.worn) == "table" then
    wardrobe.worn = {}
    for _, slot in ipairs(outfits.places) do
      local id = data.worn[slot]
      local ok = id and byId[id] and byId[id].slot == slot and wardrobe.owned[id]
      wardrobe.worn[slot] = ok and id or (slot ~= "extra" and start[slot]) or nil
    end
  end
end

return wardrobe
