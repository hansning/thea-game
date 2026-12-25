-- src/wardrobe.lua: the clothes the hero owns and wears (data/outfits.lua), and
-- their skin tone and hair colour (data/looks.lua).
--
-- What they wear is a table: { top, bottom, shoes, hat, extra, full } -> outfit ID.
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

local byId, start, arrive = {}, {}, {}
for _, o in ipairs(outfits) do
  byId[o.id] = o
  if o.start then start[o.slot] = o.id end
  if o.arrive then arrive[o.slot] = o.id end
end
arrive.top = outfits.cityTops[1]
wardrobe.byId, wardrobe.start, wardrobe.arriveIn = byId, start, arrive

local function copy(t) local c = {}; for k, v in pairs(t) do c[k] = v end; return c end

-- A skin tone or hair colour by ID; the painted one if the ID isn't known
function wardrobe.find(kind, id)
  for _, l in ipairs(looks[kind]) do if l.id == id then return l end end
  return looks[kind][1]
end

function wardrobe.fits(o, heroId)
  return o.hat ~= nil or (o.piece or o.sheet)[heroId] ~= nil
end

-- The clothes a hero can wear; just one slot's if it's given
function wardrobe.clothesFor(heroId, slot)
  local list = {}
  for _, o in ipairs(outfits) do
    if wardrobe.fits(o, heroId) and (not slot or o.slot == slot) then list[#list + 1] = o end
  end
  return list
end

-- The city tops a new game can arrive in
function wardrobe.cityTops()
  local list = {}
  for i, id in ipairs(outfits.cityTops) do list[i] = byId[id] end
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

-- The farm clothes (what a save from before clothes were saved had on)
function wardrobe.reset()
  wardrobe.worn, wardrobe.owned = copy(start), {}
  for _, o in ipairs(outfits) do if o.start or o.free then wardrobe.owned[o.id] = true end end
  wardrobe.setLook(nil)
end
wardrobe.reset()

-- A new game: home from the city in city clothes, with a few more in the bags and nothing
-- made for farm work. Mum's apron waits in the dresser, to be found there (wardrobe.search).
function wardrobe.newGame(top)
  wardrobe.reset()
  wardrobe.worn = copy(arrive)
  if byId[top or ""] then wardrobe.worn.top = top end
  for _, o in ipairs(outfits) do wardrobe.owned[o.id] = o.city or o.free or nil end
  for _, id in pairs(wardrobe.worn) do wardrobe.owned[id] = true end
end

-- Looking in the dresser: what was waiting there is found, and returned (nil = nothing new)
function wardrobe.search()
  for _, o in ipairs(outfits) do
    if o.found and not wardrobe.owned[o.id] then wardrobe.owned[o.id] = true; return o end
  end
end

-- Hats and accessories can come off, and leave nothing in their place
function wardrobe.comesOff(o) return o.slot == "extra" or o.slot == "hat" end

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
    return slot ~= "extra" and slot ~= "full" and byId[start[slot]] or nil
  end
  local hat = piece("hat")
  local full = piece("full")
  if full and full.sheet then return { full, hat }, full.sheet[heroId] end
  local body = full or piece("top")
  local list = { piece("shoes") }
  if not full then list[#list + 1] = piece("bottom") end
  list[#list + 1] = body
  list[#list + 1] = piece("extra")          -- (nil adds nothing)
  list[#list + 1] = hat
  return list, body.hands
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

-- The pictures to lay over each other for a hero in this, from the bottom up, and the ID of
-- the painted outfit whose poses and hands they have. Each layer has a file, and says how it's
-- laid (tall, cut, spots: see sprites.wear); with = the skin and hair colours it takes,
-- outfit = the clothes it is (they may have a colour of their own).
function wardrobe.layers(heroId, worn, look)
  if not require("data.heroes")[heroId] then heroId = "thea" end
  local skin, hair = wardrobe.find("skin", look.skin), wardrobe.find("hair", look.hair)
  local colours = { skin = skin.colour, skinId = skin.id, hair = hair.colour, hairId = hair.id }
  local list, hands = dressedIn(worn, heroId)
  local layers = {}
  -- a new haircut is a layer too, between the clothes and the hat. (Some clothes have their
  -- own headdress painted on: the hair stays as painted with those.)
  local style = wardrobe.styleOf(look, heroId).file
  for _, o in ipairs(list) do if o.ownHair then style = nil end end
  if style then table.insert(list, list[#list].hat and #list or #list + 1, { haircut = heroId .. "_" .. style }) end
  local spots = require("data.head_spots")[heroId .. "_" .. hands]
  for _, o in ipairs(list) do
    local file = o.haircut and "hair/" .. o.haircut
      or o.hat and "hats/" .. heroId .. "_" .. (style and style .. "_" or "") .. o.hat
    if file then                      -- first take away the old hair, or what would stick out over the hat
      layers[#layers + 1] = { file = file .. "_cut.png", tall = o.hat ~= nil, cut = true, spots = spots }
    end
    local layer = { outfit = o, tall = o.hat ~= nil, spots = file and spots, file = file and file .. ".png"
      or o.sheet and "looks/" .. heroId .. "_" .. o.sheet[heroId] .. ".png"
      or "clothes/" .. heroId .. "_" .. o.piece[heroId] .. ".png" }
    if not o.hat and (colours.skin or colours.hair) then      -- (under a new haircut, the old hair is gone)
      layer.with = (style and not o.haircut) and { skin = colours.skin, skinId = colours.skinId } or colours
    end
    layers[#layers + 1] = layer
  end
  return layers, "base.look_" .. heroId .. "_" .. hands
end

-- Colour one layer's picture: the clothes' own colour, then hair and skin.
--   data   its picture (a love ImageData)
--   marks  where hair and skin are, and their average colour (data/hero_art.lua, data/tryon_art.lua)
--   mask   the file that says which pixels are hair (red) and which skin (green)
--   boxes  where the picture isn't empty, or nil for everywhere
function wardrobe.colour(data, layer, marks, mask, boxes)
  local o, with = layer.outfit, layer.with
  if o.hue then
    local function change(_, _, r, g, b, a)
      if a <= 0.05 then return r, g, b, a end
      local h, s, v = toHSV(r, g, b)
      if o.dye then                      -- (blue to grey-blue: never skin or hair, which are warm)
        if h < 180 or h > 265 or v < 0.2 or s < 0.02 then return r, g, b, a end
        local nr, ng, nb = fromHSV(o.hue, o.sat, v)
        return nr, ng, nb, a
      end
      if not isShirt(h, s, v, a) then return r, g, b, a end
      local nr, ng, nb = fromHSV(o.hue, math.min(1, s * (o.sat or 1)), v)
      return nr, ng, nb, a
    end
    for _, box in ipairs(boxes or { { 0, 0, data:getDimensions() } }) do
      data:mapPixel(change, box[1], box[2], box[3], box[4])
      wardrobe.breathe()
    end
  end
  if not with then return end
  local maskData
  for _, mark in ipairs(marks) do
    local tint, average = with[mark.part], mark.average
    if tint then
      maskData = maskData or love.image.newImageData(mask)
      local hair = mark.part == "hair"
      local function change(x, y, r, g, b, a)
        if a == 0 then return r, g, b, a end
        local red, green = maskData:getPixel(x, y)
        if (hair and red or green) < 0.5 then return r, g, b, a end
        local nr, ng, nb = recolour.tint(mark.part, tint, average, r, g, b)
        return nr, ng, nb, a
      end
      for _, box in ipairs(mark) do data:mapPixel(change, box[1], box[2], box[3], box[4]) end
      wardrobe.breathe()
    end
  end
end

-- Dress a hero in this: what they wear, a skin tone and a hair colour. It changes the game's
-- pictures, all poses, not what's worn. Slow on the handheld: to show clothes while
-- choosing, use src/tryon.lua.
function wardrobe.dress(heroId, worn, look)
  local layers, lookId = wardrobe.layers(heroId, worn, look)
  sprites.wear(lookId, layers, wardrobe.colour, wardrobe.breathe)
end

-- Dress the hero in what's worn now
local job                  -- dressing bit by bit: a coroutine, or nil
local restAt               -- when this frame's share of it is used up
function wardrobe.apply(heroId)
  job = nil                -- (this replaces it)
  wardrobe.dress(heroId or "thea", wardrobe.worn, wardrobe.look)
end

-- The same, a little each frame, so the handheld doesn't stop: begin it here, and call
-- wardrobe.work each frame until it says true. They keep the old clothes until then.
function wardrobe.applySlowly(heroId)
  job = coroutine.create(function() wardrobe.dress(heroId or "thea", wardrobe.worn, wardrobe.look) end)
end

-- Do some of it, for about this many seconds. True = nothing left to do.
function wardrobe.work(seconds)
  if not job then return true end
  restAt = love.timer.getTime() + seconds
  local ok, problem = coroutine.resume(job)
  if not ok then job = nil; error(problem) end
  if job and coroutine.status(job) == "dead" then job = nil end
  return job == nil
end

-- Called between the small parts of dressing: stop here for this frame if the time is up
function wardrobe.breathe()
  if job and coroutine.running() == job and love.timer.getTime() > restAt then coroutine.yield() end
end

-- Put on something they own (or take off a hat or an accessory). The game's pictures
-- stay as they are until wardrobe.apply. Returns "worn" or "off".
function wardrobe.putOn(id)
  wardrobe.worn = wardrobe.with(wardrobe.worn, id)
  return wardrobe.comesOff(byId[id]) and not wardrobe.worn[byId[id].slot] and "off" or "worn"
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
  local put = wardrobe.putOn(id)
  wardrobe.apply(heroId)
  return put == "off" and put or result
end

-- ------------------------------------------------------------ saving
-- Saved by outfit ID, never by list position.
function wardrobe.saveData()
  local owned = {}
  for id in pairs(wardrobe.owned) do table.insert(owned, id) end
  table.sort(owned)
  -- the farm clothes and apron they don't have yet (older saves have no list: they own them all)
  local toFind = {}
  for _, o in ipairs(outfits) do if o.start and not wardrobe.owned[o.id] then toFind[#toFind + 1] = o.id end end
  return { worn = copy(wardrobe.worn), owned = owned, look = wardrobe.look, toFind = toFind }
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
  for _, id in ipairs(data.toFind or {}) do wardrobe.owned[id] = nil end
  wardrobe.setLook(data.look)                           -- saves from before looks: as painted
  if type(data.worn) == "string" then                   -- up to version 22: one whole outfit
    for _, id in ipairs(meaning(data.worn)) do
      if wardrobe.owned[id] then wardrobe.worn = wardrobe.with(wardrobe.worn, id) end
    end
    -- (only the recoloured shirts were painted with the apron on)
    if not (byId[data.worn] and byId[data.worn].swatch) then wardrobe.worn.extra = nil end
  elseif type(data.worn) == "table" then
    wardrobe.worn = {}
    for _, slot in ipairs(outfits.slots) do
      local id = data.worn[slot.id]
      local ok = id and byId[id] and byId[id].slot == slot.id and wardrobe.owned[id]
      wardrobe.worn[slot.id] = ok and id or (slot.id ~= "extra" and start[slot.id]) or nil
    end
  end
end

return wardrobe
