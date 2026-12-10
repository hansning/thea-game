-- data/items.lua: things Thea can carry in her bag.
-- icon = which 16x16 picture in assets/sprites/tools.png (counting from 1).

local items = {
  ["base.wood"]  = { name = "Wood",  icon = 8,  about = "Fallen branches. A few turn up each morning." },
  ["base.stone"] = { name = "Stone", icon = 9,  about = "Turns up when you loosen the soil, or lies about the farm." },
  ["base.fibre"] = { name = "Fibre", icon = 10, about = "Cut grass. You get some every time you mow." },
  ["base.earth"] = { name = "Earth", icon = 16, about = "Dug up with the shovel. Pile it up to raise the ground, or fill a pond." },
  ["base.mulch"] = { name = "Straw mulch", icon = 7, about = "Spread it on a plot to keep it wet longer." },
  ["base.scarecrow"] = { name = "Scarecrow", icon = 18, about = "Set it down near your crops (A). Move it every few days." },
  ["base.wind_chime"] = { name = "Wind chime", icon = 19, about = "Set it down near your crops (A). Best on windy days." },
  -- spoiled produce (src/freshness.lua); a compost pile to use it comes later. Stand-in icon.
  ["base.compost"] = { name = "Compost scraps", icon = 16, about = "Produce that went off. Saved for a compost pile." },
  ["base.roast_carrots"] = { name = "Roasted carrots", icon = 13, about = "Eat for energy." },
  ["base.carrot_soup"] = { name = "Carrot soup", icon = 14, about = "Eat for energy." },
}

-- Every crop is an item too, once it's picked (same ID as the crop).
-- crop = true means "draw its ripe picture" instead of an icon.
-- Its seeds are an item too: "base.tomato" seeds are "base.tomato_seeds".
for id, crop in pairs(require("data.crops")) do
  items[id] = { name = crop.name, crop = true, about = "Picked from the garden. Sell it at the farm stand." }
  items[id .. "_seeds"] = { name = crop.name .. " seeds", icon = 3, seedsOf = id,
    about = "Plant with the seed pouch. Order more at the mailbox." }
end

return items
