-- data/recipes.lua: what Thea can craft (press X). Kept small on purpose:
-- add more here later.
--   needs = list of { item id, how many }
--   makes = { item id, how many } for things that go in the bag
--   once = true for something you only build once (an upgrade or a building)
--   icon = which 16x16 picture in assets/sprites/tools.png
--   year = only shown from this year of the farm on, here and at the hardware store
--   skill = only shown once Thea has this skill (data/stats.lua)

local recipes = {
  { id = "base.mulch", name = "Straw mulch", icon = 7,
    needs = { { "base.fibre", 3 } }, makes = { "base.mulch", 2 },
    about = "Spread on a plot: it stays wet twice as long." },
  { id = "base.big_can", name = "Bigger watering can", icon = 12, once = true,
    needs = { { "base.wood", 2 }, { "base.stone", 3 } },
    about = "Holds 14 waterings instead of 8." },
  { id = "base.bee_hotel", name = "Bee hotel", icon = 11, once = true,
    needs = { { "base.wood", 3 }, { "base.fibre", 2 } },
    about = "A home for wild bees. More bees visit." },
  { id = "base.scarecrow", name = "Scarecrow", icon = 18,
    needs = { { "base.wood", 2 }, { "base.fibre", 4 } }, makes = { "base.scarecrow", 1 },
    about = "Keeps the raccoon off nearby crops, until it gets used to it." },
  { id = "base.wind_chime", name = "Wind chime", icon = 19,
    needs = { { "base.wood", 2 }, { "base.fibre", 1 }, { "base.stone", 1 } }, makes = { "base.wind_chime", 1 },
    about = "Startles the raccoon with a clatter. Swap it with the scarecrow so it doesn't get used to either." },
  -- glass and plastic over the beds (data/covers.lua, Hans 2026-12-22). Not a beginner's
  -- job (Hans, 2026-12-25): low tunnels and cold frames in year 2, the poly tunnel in year 3.
  { id = "base.cold_frame", name = "Cold frame", icon = 120, skill = "base.tinkerer", year = 2,
    needs = { { "base.wood", 3 }, { "base.fibre", 1 } }, makes = { "base.cold_frame", 1 },
    about = "A bed under glass: no frost, and spring and autumn feel like summer." },
  { id="base.insect_net", name="Insect netting", icon="base.insect_net",
    needs={{"base.wood",1},{"base.fibre",4}}, makes={"base.insect_net",3},
    about=require("data.covers")["base.insect_net"].about },
  { id = "base.tunnel", name = "Low tunnel", icon = 121, year = 2,
    needs = { { "base.wood", 2 }, { "base.fibre", 6 } }, makes = { "base.tunnel", 3 },
    about = "3 sections of hoops and cover. Keeps frost off a row, but rain too." },
  { id = "base.poly_tunnel", name = "Poly tunnel", icon = 122, skill = "base.tinkerer", year = 3,
    needs = { { "base.wood", 12 }, { "base.stone", 4 }, { "base.fibre", 20 } }, makes = { "base.poly_tunnel", 1 },
    about = "Walk-in, unheated. No frost, and hardy crops grow slowly in winter." },
  -- beekeeping (data/bees.lua, 2026-12-11).
  { id="base.trellis", name="Trellis", icon=8,
    needs={{"base.wood",2},{"base.fibre",1}}, makes={"base.trellis",1},
    about="Set before planting or beside a sprout. One extra tomato or snow pea per pick." },
  { id="base.stepping_stone", name="Stepping stone", icon="base.stepping_stone",
    needs={{"base.stone",1}}, makes={"base.stepping_stone",2},
    about="Just for looks. I can walk across it. Lift with B." },
  { id="base.edging", name="Garden edging", icon="base.edging",
    needs={{"base.wood",1}}, makes={"base.edging",2},
    about="Just for looks. It lines up with its neighbour. Lift with B." },
  { id="base.birdhouse", name="Birdhouse", icon="base.birdhouse",
    needs={{"base.wood",3}}, makes={"base.birdhouse",1},
    about="Just for looks. I can paint it. No birds yet. Lift with B." },
  { id="base.toad_house", name="Toad house", icon="base.toad_house", once=true,
    needs={{"base.stone",4}},
    about="A cool, shady shelter. A toad may come and eat slugs within three tiles." },
  { id="base.cellar", name="Cold cellar", icon="base.cellar", once=true,
    needs={{"base.wood",8},{"base.stone",6}},
    about="Keep vegetables cool outside. I can move it when empty (B)." },
  { id="base.compost_bin", name="Compost bin", icon="base.compost_bin", once=true,
    needs={{"base.wood",6}}, about="Add four scraps and two fibre. Give it five mornings outside winter." },
  { id = "base.coop", name = "Hen coop", icon = "base.coop", once = true,
    needs = require("data.breeds").needs,
    about = "A snug roost for four hens. Choose their breeds at the mailbox." },
  { id = "base.beehive", name = "Beehive", icon = 118, once = true,
    needs = { { "base.wood", 6 }, { "base.stone", 2 } },
    about = "Stacked boxes for honeybees. Set it down near flowers, then order a colony at the mailbox in spring." },
  -- catching gear (data/catching.lua).
  { id = "base.bug_net", name = "Bug net", icon = 125, once = true,
    needs = { { "base.wood", 1 }, { "base.fibre", 3 } },
    about = "Catch a bug (B) for a close look, then let it go." },
  { id = "base.crate", name = "Crate", icon = 124, once = true,
    needs = { { "base.wood", 4 } },
    about = "Tire a small or medium animal out, then crate it (B). Let it go at the gate, or on the farm." },
  -- tapping maples and birches for sap (data/plants.lua, 2026-12-10).
  { id = "base.sap_tap", name = "Sap tap and pail", icon = 113,
    needs = { { "base.wood", 2 }, { "base.stone", 1 } }, makes = { "base.sap_tap", 1 },
    about = "A spout and a pail for a sugar maple (end of winter) or a paper birch (early spring)." },
  -- the Fivesday farmers market (data/farmers_market.lua).
  { id = "base.wheelbarrow", name = "Wheelbarrow", icon = 123, once = true,
    needs = { { "base.wood", 6 }, { "base.stone", 2 } },
    about = "Load produce at the farm stand and bring 24 bunches to Fivesday market." },
  -- push tools (data/tools.lua, same IDs); a big tool, so it waits on the shed's tool rack
  { id = "base.push_mower", name = "Push mower", icon = 20, once = true,
    needs = { { "base.wood", 3 }, { "base.stone", 6 } },
    about = "Cuts a row of three patches at a push. No engine, no fuel." },
  { id = "base.wheel_hoe", name = "Wheel hoe", icon = 21, once = true,
    needs = { { "base.wood", 4 }, { "base.stone", 4 } },
    about = "Smooths a row of three loosened patches into beds at a push." },
  { id = "base.push_seeder", name = "Push seeder", icon = 22, once = true,
    needs = { { "base.wood", 5 }, { "base.stone", 3 } },
    about = "Sows a row of three patches at a push." },
}

-- Seed saving (the Seed Saver skill): one picked crop gives two of its seeds.
-- crop = shown with that crop's picture instead of an icon.
local crops = require("data.crops")
local ids = {}
for id in pairs(crops) do ids[#ids + 1] = id end
table.sort(ids)
for _, id in ipairs(ids) do
  recipes[#recipes + 1] = { id = id .. "_saved_seeds", name = crops[id].name .. " seeds", crop = id,
    skill = "base.seed_saver", needs = { { id, 1 } }, makes = { id .. "_seeds", 2 },
    about = "Dry the seeds from one, the way Mum did." }
end

return recipes
