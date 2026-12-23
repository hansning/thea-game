-- data/plants.lua: the trees and shrubs that give food or sap (Hans,
-- 2026-12-10): nut trees, the pawpaw, native shrubs, and which trees can be
-- tapped. Real facts and sources are in research/trees.lua.
--
-- They aren't letters in the map's rows (src/map.lua is running out of
-- letters): each region lists where its plants stand, under "places" below,
-- counting columns and rows from that region's own top-left tile. src/map.lua
-- puts them on the map (map.plantAt) and adds the trees to map.trees, so
-- they are drawn, chopped and drop branches like the farm's other trees.
--
-- Each kind:
--   name   = what it's called (lower case, like data/trees.lua)
--   form   = "tree" or "shrub"
--   art    = trees: the row of ChatGPT's native tree sheet to stand in
--            (data/tree_art.lua), and a size; shrubs: the pose in the painted
--            shrub sheet (data/painted.lua "base.shrubs")
--   gives  = what Thea can pick from it, and when: the item, how many each
--            time, and the season window (from / to = { season, part }, a
--            season being ten parts long: data/calendar.lua). It can be
--            picked again after "every" days.
--   drops  = true: on the farm, it also drops them on the ground under it
--            each morning in season (src/pickups.lua), like branches
--   tap    = sap: { item, pails a day, window } (data/plants.lua "taps" below)
--   guide  = a line for the field guide (src/journal.lua), from the research
--   native = false for the two the settlers and Thea's parents brought

local plants = {}

plants.kinds = {
  -- nut trees ---------------------------------------------------------------
  ["base.shagbark_hickory"] = {
    name = "shagbark hickory", form = "tree", art = { row = 14, scale = 1 },
    gives = { item = "base.hickory_nuts", n = 3, from = { "autumn", 1 }, to = { "autumn", 7 }, every = 2 },
    drops = true,
    guide = "Long strips of grey bark hang loose on older trees. Now I know why this hickory looks so shaggy!",
  },
  ["base.black_walnut"] = {
    name = "black walnut", form = "tree", art = { row = 15, scale = 1 },
    gives = { item = "base.black_walnuts", n = 2, from = { "autumn", 2 }, to = { "autumn", 8 }, every = 2 },
    drops = true,
    guide = "I heard a thump and found a green ball. The husk around a black walnut can stain fingers brown.",
  },
  ["base.pawpaw"] = {
    name = "pawpaw", form = "tree", art = { row = 7, scale = 0.7 }, native = false,
    gives = { item = "base.pawpaw_fruit", n = 2, from = { "autumn", 1 }, to = { "autumn", 4 }, every = 1 },
    guide = "Mum and Dad planted these trees. A ripe pawpaw has soft flesh like custard.",
  },

  -- by the water --------------------------------------------------------------
  -- (Hans, 2026-12-11: willows by the ponds and the river mouth.) Nothing to
  -- pick yet; it chops and drops branches like the other trees.
  ["base.black_willow"] = {
    name = "black willow", form = "tree", art = { row = 13, scale = 1 },
    guide = "I followed a row of willows to the creek. Their roots help hold the bank together.",
  },

  -- shrubs ------------------------------------------------------------------
  ["base.serviceberry"] = {
    name = "serviceberry", form = "shrub", art = "serviceberry",
    blooms = { spring = true },   -- bees visit its flowers (data/bees.lua)
    gives = { item = "base.serviceberries", n = 4, from = { "summer", 1 }, to = { "summer", 4 }, every = 2 },
    guide = "White flowers dust the branches early in spring. I'll race the birds for purple fruit in summer.",
  },
  ["base.american_hazelnut"] = {
    name = "American hazelnut", form = "shrub", art = "hazelnut",
    gives = { item = "base.hazelnuts", n = 3, from = { "summer", 9 }, to = { "autumn", 4 }, every = 2 },
    guide = "I spotted a little green ruffle among the leaves. A leafy husk wraps each ripening hazelnut.",
  },
  ["base.prickly_ash"] = {
    name = "prickly ash", form = "shrub", art = "prickly_ash",
    blooms = { spring = true },   -- bees visit its flowers (data/bees.lua)
    gives = { item = "base.prickly_ash_berries", n = 2, from = { "summer", 8 }, to = { "autumn", 3 }, every = 3 },
    guide = "I keep my sleeves clear of the prickles. Giant swallowtail caterpillars feed on these leaves.",
  },
  ["base.staghorn_sumac"] = {
    name = "staghorn sumac", form = "shrub", art = "sumac",
    blooms = { summer = true },   -- bees visit its flowers (data/bees.lua)
    gives = { item = "base.sumac_heads", n = 2, from = { "summer", 6 }, to = { "autumn", 5 }, every = 3 },
    guide = "The young twigs wear a coat of soft hairs. They remind me of velvet on a deer's antlers.",
  },
  ["base.red_osier_dogwood"] = {
    name = "red osier dogwood", form = "shrub", art = "dogwood",
    blooms = { spring = true, summer = true },   -- bees visit its flowers (data/bees.lua)
    guide = "I can pick this shrub out even in a snowstorm. Its young stems turn bright red in winter. I leave the white berries for the birds.",
  },
  ["base.lilac"] = {
    name = "lilac", form = "shrub", art = "lilac", native = false,
    blooms = { spring = true },   -- bees visit its flowers (data/bees.lua)
    gives = { item = "base.lilac_sprig", n = 1, from = { "spring", 6 }, to = { "spring", 10 }, every = 1 },
    guide = "I could smell the lilacs before I saw the old garden. Settlers brought these fragrant shrubs from Europe.",
  },
}

-- Tapping (src/plants.lua): the farm's sugar maples and paper birches, by
-- their tree ID (data/trees.lua). Sap runs on thawing days after frozen
-- nights: maples at the end of winter, birches just after, in early spring.
-- One pail is about 2 litres, so 20 maple pails (40 litres) boil down to a
-- litre of syrup, and birch needs 50 pails (100 litres): data/meals.lua.
plants.taps = {
  ["base.sugar_maple"] = { item = "base.maple_sap", perDay = 4, from = { "winter", 7 }, to = { "spring", 2 } },
  ["base.paper_birch"] = { item = "base.birch_sap", perDay = 8, from = { "spring", 2 }, to = { "spring", 6 } },
}
plants.pailHolds = 12   -- a pail on the tree holds this many pails' worth before it spills over

-- Where they stand. Each: { kind ID, column, row }, counted from the
-- region's top-left tile (tests/plants.lua checks each is on open ground).
plants.places = {
  farm = {
    -- (placed like the farm painting's trees and bushes, 2026-12-22)
    -- lilacs by the porch and the greenhouse, and the old pawpaw patch behind them
    { "base.lilac", 26, 11 }, { "base.lilac", 20, 19 },
    { "base.pawpaw", 12, 20 }, { "base.pawpaw", 13, 16 },
    -- nut trees out in the wild land
    { "base.shagbark_hickory", 47, 23 }, { "base.shagbark_hickory", 12, 29 },
    { "base.black_walnut", 53, 33 }, { "base.black_walnut", 6, 18 },
    -- shrubs round the yard and the beds
    { "base.serviceberry", 11, 28 }, { "base.american_hazelnut", 36, 26 }, { "base.staghorn_sumac", 36, 31 },
    { "base.red_osier_dogwood", 32, 36 }, { "base.serviceberry", 18, 36 }, { "base.american_hazelnut", 11, 31 },
    { "base.staghorn_sumac", 20, 10 }, { "base.prickly_ash", 42, 22 },
    -- along the fences and down by the shore
    { "base.american_hazelnut", 58, 13 }, { "base.prickly_ash", 2, 30 }, { "base.serviceberry", 42, 6 },
    { "base.staghorn_sumac", 47, 42 }, { "base.staghorn_sumac", 16, 41 },
    { "base.red_osier_dogwood", 12, 43 }, { "base.red_osier_dogwood", 36, 43 },
    -- willows by the ponds and at the river mouth (2026-12-11)
    { "base.black_willow", 2, 19 }, { "base.black_willow", 46, 28 }, { "base.black_willow", 7, 21 },
    { "base.black_willow", 112, 82 },
  },
  north_woods = {
    { "base.shagbark_hickory", 30, 8 }, { "base.shagbark_hickory", 46, 21 },
    { "base.black_walnut", 8, 30 }, { "base.black_walnut", 50, 24 },
    { "base.american_hazelnut", 20, 5 }, { "base.american_hazelnut", 52, 33 },
    { "base.serviceberry", 40, 4 }, { "base.serviceberry", 24, 48 },
    { "base.red_osier_dogwood", 18, 6 }, { "base.red_osier_dogwood", 23, 22 },
    { "base.staghorn_sumac", 58, 13 },
    { "base.prickly_ash", 36, 30 }, { "base.prickly_ash", 12, 36 },
  },
  -- the woods test scene (data/places.lua base.scene_woods), placed like the target painting
  scene_woods = {
    { "base.staghorn_sumac", 17, 19 }, { "base.serviceberry", 20, 18 }, { "base.red_osier_dogwood", 25, 22 }, { "base.american_hazelnut", 27, 20 }, { "base.staghorn_sumac", 23, 25 }, { "base.red_osier_dogwood", 24, 29 }, { "base.american_hazelnut", 30, 22 }, { "base.staghorn_sumac", 20, 29 }, { "base.serviceberry", 19, 19 }, { "base.staghorn_sumac", 18, 22 }, { "base.serviceberry", 29, 24 }, { "base.red_osier_dogwood", 25, 33 }, { "base.staghorn_sumac", 23, 20 }, { "base.serviceberry", 23, 17 },
  },
  -- the farm test scene (data/places.lua base.scene_farm)
  scene_farm = {
    { "base.staghorn_sumac", 21, 31 }, { "base.serviceberry", 22, 15 }, { "base.red_osier_dogwood", 24, 15 }, { "base.american_hazelnut", 37, 33 }, { "base.staghorn_sumac", 46, 34 }, { "base.serviceberry", 34, 41 }, { "base.red_osier_dogwood", 42, 40 }, { "base.american_hazelnut", 28, 14 }, { "base.staghorn_sumac", 24, 38 }, { "base.american_hazelnut", 25, 20 },
  },
  village = {
    { "base.lilac", 15, 7 }, { "base.lilac", 3, 16 }, { "base.lilac", 86, 16 },
    { "base.serviceberry", 119, 17 }, { "base.serviceberry", 121, 63 },
    { "base.staghorn_sumac", 4, 75 }, { "base.staghorn_sumac", 68, 76 },
    { "base.red_osier_dogwood", 15, 57 },
    -- garden shrubs beside the houses (2026-12-15)
    { "base.lilac", 75, 23 }, { "base.serviceberry", 12, 22 }, { "base.red_osier_dogwood", 75, 75 }, { "base.american_hazelnut", 46, 53 }, { "base.staghorn_sumac", 37, 42 }, { "base.lilac", 24, 23 }, { "base.serviceberry", 119, 4 }, { "base.red_osier_dogwood", 39, 8 }, { "base.american_hazelnut", 100, 23 }, { "base.staghorn_sumac", 56, 4 }, { "base.lilac", 69, 22 }, { "base.serviceberry", 5, 5 }, { "base.red_osier_dogwood", 27, 41 }, { "base.american_hazelnut", 97, 61 }, { "base.staghorn_sumac", 37, 59 }, { "base.lilac", 23, 8 }, { "base.serviceberry", 63, 52 }, { "base.red_osier_dogwood", 87, 8 }, { "base.american_hazelnut", 106, 50 }, { "base.staghorn_sumac", 74, 42 }, { "base.lilac", 32, 22 }, { "base.serviceberry", 17, 22 }, { "base.red_osier_dogwood", 108, 4 }, { "base.american_hazelnut", 4, 22 }, { "base.staghorn_sumac", 64, 63 }, { "base.lilac", 73, 63 }, { "base.serviceberry", 68, 53 }, { "base.red_osier_dogwood", 112, 24 }, { "base.american_hazelnut", 104, 64 }, { "base.staghorn_sumac", 88, 23 },
  },
}

-- The season windows as days of the year (day 1 = the first of winter), for src/plants.lua
local calendar = require("data.calendar")
local SEASON_INDEX = {}
for i, s in ipairs(calendar.seasons) do SEASON_INDEX[s.key] = i - 1 end
function plants.firstDay(at) return SEASON_INDEX[at[1]] * calendar.daysPerSeason + calendar.partStart(at[2]) end
function plants.lastDay(at) return SEASON_INDEX[at[1]] * calendar.daysPerSeason + calendar.partEnd(at[2]) end

return plants
