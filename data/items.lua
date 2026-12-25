-- data/items.lua: things Thea can carry in her bag.
-- icon = which 16x16 picture in assets/sprites/tools.png (counting from 1).

local items = {
  ["base.birdhouse"] = {name="Birdhouse",icon="base.birdhouse",about="Just for looks. I can paint it. No birds yet. Lift with B."},
  ["base.edging"] = {name="Garden edging",icon="base.edging",about="Just for looks. It lines up with its neighbour. Lift with B."},
  ["base.stepping_stone"] = {name="Stepping stone",icon="base.stepping_stone",about="Just for looks. I can walk across it. Lift with B."},
  ["base.wood"]  = { name = "Wood",  icon = 8,  about = "Fallen branches. A few turn up each morning." },
  ["base.stone"] = { name = "Stone", icon = 9,  about = "Turns up when you loosen the soil, or lies about the farm." },
  ["base.fibre"] = { name = "Fibre", icon = 10, about = "Cut grass. You get some every time you mow." },
  ["base.earth"] = { name = "Earth", icon = 16, about = "Dug up with the shovel. Pile it up to raise the ground, or fill a hole or a pond." },
  ["base.trellis"] = {name="Trellis",icon=8,about="Set before planting or beside a sprout. Lift with B when empty."},
  ["base.mulch"] = { name = "Straw mulch", icon = 7, about = "Spread it on a plot to keep it wet longer." },
  ["base.scarecrow"] = { name = "Scarecrow", icon = 18, about = "Set it down near your crops (A). Move it every few days." },
  ["base.cold_frame"] = { name = "Cold frame", icon = 120, about = "Set it down on open ground (A)." },
  ["base.insect_net"] = require("data.covers")["base.insect_net"],
  ["base.tunnel"] = { name = "Low tunnel section", icon = 121, about = "Set them end to end over a bed (A)." },
  ["base.poly_tunnel"] = { name = "Poly tunnel", icon = 122, about = "Set it down on flat, open ground (A)." },
  ["base.wind_chime"] = { name = "Wind chime", icon = 19, about = "Set it down near your crops (A). Best on windy days." },
  ["base.finished_compost"] = { name="Finished compost", icon="base.finished_compost", about="Spread on loose soil or a bed before planting." },
  ["base.compost"] = { name = "Compost scraps", icon = 126, about = "Weeds and spoiled produce for the compost bin." },
  ["base.roast_carrots"] = { name = "Roasted carrots", icon = 13, about = "Eat for energy." },
  ["base.carrot_soup"] = { name = "Carrot soup", icon = 14, about = "Eat for energy." },

  -- Foraged from trees and shrubs (data/plants.lua, 2026-12-10). forage =
  -- true puts them on the backpack's Bag page. keeps = days it stays good
  -- in the cold (src/freshness.lua; half that out in the bag), like crops.
  -- Icons 101 and up are painted (data/painted.lua toolIcons).
  ["base.hickory_nuts"] = { name = "Hickory nuts", icon = 101, forage = true,
    about = "Sweet nuts from the shagbark hickory. Eat a handful for energy." },
  ["base.black_walnuts"] = { name = "Black walnuts", icon = 102, forage = true,
    about = "Rich, strong nuts. The husks stain your hands brown." },
  ["base.hazelnuts"] = { name = "Hazelnuts", icon = 103, forage = true,
    about = "Small sweet nuts from the hazel shrubs." },
  ["base.pawpaw_fruit"] = { name = "Pawpaws", icon = 104, forage = true, keeps = 3,
    about = "Soft, custardy fruit that tastes of banana and mango. Eat them quickly!" },
  ["base.serviceberries"] = { name = "Serviceberries", icon = 105, forage = true, keeps = 3,
    about = "Sweet purple berries, ripe in early summer." },
  ["base.prickly_ash_berries"] = { name = "Prickly ash berries", icon = 106, forage = true,
    about = "A lemony, tingly spice. Cook it with carrots at the stove." },
  ["base.sumac_heads"] = { name = "Sumac heads", icon = 107, forage = true,
    about = "Fuzzy red fruit cones. Steep them for a lemony drink at the stove." },
  ["base.lilac_sprig"] = { name = "Lilac sprig", icon = 108, forage = true, keeps = 3,
    about = "It smells like spring. It won't last long in a pocket." },
  ["base.maple_sap"] = { name = "Maple sap", icon = 109, forage = true, keeps = 6,
    about = "A pail (2 litres) of sap, clear as water and faintly sweet. Boil 20 pails into syrup at the stove." },
  ["base.birch_sap"] = { name = "Birch sap", icon = 110, forage = true, keeps = 6,
    about = "A pail (2 litres) of birch sap. Birch needs 50 pails for one bottle of syrup." },
  ["base.maple_syrup"] = { name = "Maple syrup", icon = 111, about = "Boiled down from 40 litres of sap." },
  ["base.birch_syrup"] = { name = "Birch syrup", icon = 112, about = "Dark and tangy, and rarer than maple." },
  ["base.sap_tap"] = { name = "Sap tap and pail", icon = 113, forage = true,
    about = "Face a sugar maple (end of winter) or a paper birch (early spring) and press A to tap it." },
  ["base.sumac_ade"] = { name = "Sumac-ade", icon = 114, about = "Pink, lemony and cool." },
  -- beekeeping (src/bees.lua, 2026-12-11). Honey never spoils, so its keeps
  -- is ten years; cured = it keeps as well out of the cold.
  -- (forage = true only puts them on the backpack's Bag page)
  ["base.honey"] = { name = "Honey", icon = 116, keeps = 3650, cured = true, forage = true,
    about = "A 500 g jar of wildflower honey from my own hive. It never goes off." },
  ["base.beeswax"] = { name = "Beeswax", icon = 117, keeps = 3650, cured = true, forage = true,
    about = "A golden block of wax from the honeycomb. It smells sweet." },
  ["base.honey_carrots"] = { name = "Honey-glazed carrots", icon = 119, about = "Eat for energy." },
  ["base.peppery_carrots"] = { name = "Peppery carrots", icon = 115, about = "Roasted carrots with a tingle." },
  -- from the bakery (data/bakery.lua)
  ["base.butter_tart"] = { name = "Butter tart", icon = "base.butter_tart", about = "Eat for energy." },
  ["base.rye_loaf"] = { name = "Rye loaf", icon = "base.rye_loaf", about = "Eat for energy." },
  ["base.onion_pie"] = { name = "Onion pie", icon = "base.onion_pie", about = "Eat for energy." },
}

-- Every crop is an item too, once it's picked (same ID as the crop).
-- crop = true means "draw its ripe picture" instead of an icon.
-- Its seeds are an item too: "base.tomato" seeds are "base.tomato_seeds".
for id, crop in pairs(require("data.crops")) do
  items[id] = { name = crop.name, crop = true, about = "Picked from the garden. Sell it at the farm stand." }
  items[id .. "_seeds"] = { name = crop.name .. " seeds", icon = 3, seedsOf = id,
    about = "Plant with the seed pouch. Order more at the mailbox." }
end

-- Seedlings from the potting bench (data/seedlings.lua): "base.tomato_seedling".
-- They're drawn as the crop's young plant, and don't go off (keeps, as for honey).
for id in pairs(require("data.seedlings").kinds) do
  local name = require("data.crops")[id].name
  items[id .. "_seedling"] = { name = name .. " seedling", icon = 3, seedlingOf = id, forage = true, keeps = 3650, cured = true,
    about = "Started on Mum's potting bench. Plant it with the seed pouch, or sell it at the farm stand." }
end

for id,egg in pairs(require("data.breeds").eggs) do
  items[id] = {name=egg.name, icon=id, keeps=14, about="From our hens. I can sell it at the stand."}
end

local paints = require("data.paints")
for id,tin in pairs(paints.tins) do
  items[id] = {name=tin.colour:gsub("^%l",string.upper).." paint", icon=id,
    about="One coat for the pump, mailbox, stand or shed. Brush included."}
end

return items
