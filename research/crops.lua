-- research/crops.lua: real-world facts about each crop, gathered by Claude
-- (Thea's researcher since 2026-12-06; Gemini did this job before).
-- Not loaded by the game. Claude turns these facts into game numbers in
-- data/crops.lua (see docs/DATA_GUIDE.md for every field and the rules).
-- Keys are the game IDs, so data, sprites and research all match.
--
-- Local climate (Prince Edward County, Ontario): Canadian hardiness zone about 6a.
-- Nearest listed frost dates are Kingston's: last spring frost about May 2, first
-- autumn frost about October 10 (tdc.ca). Ontario's planting tables put hardy crops
-- (peas, onions, cabbage family) in the ground from late April, tender ones (tomatoes,
-- beans, corn) from mid-May, and the most tender (peppers, squash) from late May.
--
-- How sure is each number?
--   status = "checked": every number has a source below.
--   status = "draft":   some numbers are typical seed-catalogue figures that still
--                       need a source; the comment on the entry says which.
-- Prices are a rough guide only: one farm stand price list (2025, place not stated)
-- and one Ontario pick-your-own farm. Real County market prices beat these;
-- correct them freely.

-- Sources used by several entries (title and link).
local ON_ZONES = "Ontario Ministry of Agriculture (OMAFRA), Climate zones and planting dates for vegetables in Ontario: https://www.ontario.ca/page/climate-zones-and-planting-dates-vegetables-ontario"
local FROST = "tdc.ca, Canadian frost dates (Kingston: May 2 / Oct 10): https://tdc.ca/canadian_frost_dates.htm"
local TMU = "Toronto Metropolitan University Urban Farm, Crop reference chart (days to maturity, harvest weeks): https://torontomu.ca/content/ryerson/university-business-services/urban-farm/resources/crop-reference-chart-crop-planning.html"
local UMAINE = "University of Maine Cooperative Extension, Planting chart for the home vegetable garden (spacing, yields): https://extension.umaine.edu/gardening/?p=8915"
local ASIAN = "OMAFRA, Asian vegetables grown in Ontario: https://www.ontario.ca/page/asian-vegetables-grown-ontario"
local RABBITS = "University of Maryland Extension, Eastern cottontail rabbits in gardens (what they eat and avoid): https://www.extension.umd.edu/resource/eastern-cottontail-rabbits-gardens-and-home-landscapes-fs-2024-0703"
local PRICES = "2025 Farm Store and Market Master Produce List (farm stand price list; place not stated): https://static1.squarespace.com/static/61ddad815f23d9286ca6ab1c/t/682e013031a06f30b3ede368/1747845424257/2025+Produce+Price+List.pdf"
local PYO = "Barrie Hill Farms (Ontario), pick-your-own prices: https://barriehillfarms.com/pyo-pricing/"

return {
  ["base.carrot"] = {
    status = "checked",
    name = "Carrot", latin = "Daucus carota subsp. sativus",
    sowing = "direct",               -- "direct" (seed in the ground) or "transplant"
    daysToHarvest = { 56, 80 },      -- from sowing (direct) or setting out (transplant)
    season = "cool",                 -- "cool" or "warm"
    frost = "half-hardy",            -- Ontario plants it with cauliflower, after the hardiest crops
    water = "medium",                -- "low", "medium" or "high"
    spacingCm = 6, heightCm = 30, spreadCm = 10,   -- 5 to 8 cm apart, rows 30 to 45 cm
    harvest = "once",                -- "once" or "repeat"
    harvestWeeks = 5,                -- a sowing can be pulled over about 5 weeks
    yieldPerPlant = "1 root; about 4.5 kg per 3 m row",
    priceCAD = { 4, 4, "bunch with tops (about 700 g)" },
    habit = "Slow to sprout; keep the bed moist. Can stay in the ground for weeks once ready.",
    pests = { "base.cottontail" },   -- game IDs of animals that eat it (see wildlife.lua)
    friends = { "base.onion" },      -- companion plants (game IDs)
    looks = "Feathery bright-green tops; orange tapered root, shoulder shows at the soil.",
    sources = { ON_ZONES, TMU, UMAINE, RABBITS, PRICES },
  },

  ["base.bok_choy"] = {
    status = "checked",
    name = "Bok choy", latin = "Brassica rapa subsp. chinensis",
    sowing = "direct",               -- direct seed or transplants both work
    daysToHarvest = { 45, 60 },
    season = "cool",
    frost = "hardy",                 -- OMAFRA: frost tolerant, takes mild frosts
    water = "high",
    spacingCm = 15, heightCm = 30, spreadCm = 25,   -- rows 45 cm apart
    harvest = "once",
    harvestWeeks = nil,
    yieldPerPlant = "1 head",
    priceCAD = { 3, 3, "per 450 g (one or more heads)" },
    habit = "Bolts (flowers) under long summer days, sudden temperature swings or a cold snap early on. Sow from April to mid-August; spring and late summer sowings do best.",
    pests = { "base.cottontail" },   -- also flea beetles (the main insect pest in Ontario)
    friends = {},
    looks = "Upright rosette of glossy dark-green spoon leaves on thick white stalks.",
    sources = { "OMAFRA CropOp, Bok choy: https://www.omafra.gov.on.ca/CropOp/en/spec_veg/brassicas/bokc.html", ASIAN, TMU, RABBITS, PRICES },
  },

  ["base.cauliflower"] = {
    -- Draft: days, spacing and height are typical seed-catalogue figures, not yet sourced.
    status = "draft",
    name = "Cauliflower", latin = "Brassica oleracea var. botrytis",
    sowing = "transplant",
    daysToHarvest = { 55, 80 },      -- from setting out
    season = "cool",
    frost = "half-hardy",            -- Ontario calls it moderately hardy
    water = "high",
    spacingCm = 45, heightCm = 45, spreadCm = 60,
    harvest = "once",
    harvestWeeks = nil,
    yieldPerPlant = "1 head",
    priceCAD = { 3, 3, "head" },
    habit = "Needs steady water and cool weather. Leaves are tied over the head to keep it white. Stress makes tiny 'button' heads.",
    pests = { "base.cottontail" },
    friends = { "base.onion" },
    looks = "Big blue-green leaves cupped around a firm creamy-white head.",
    sources = { ON_ZONES, RABBITS, PRICES },
  },

  ["base.gai_lan"] = {
    status = "checked",
    name = "Gai lan (Chinese broccoli)", latin = "Brassica oleracea var. alboglabra",
    sowing = "direct",               -- usually direct seeded
    daysToHarvest = { 50, 55 },
    season = "cool",
    frost = "hardy",                 -- OMAFRA: frost tolerant
    water = "medium",
    spacingCm = 10, heightCm = 20, spreadCm = 20,   -- 5 to 15 cm in the row, rows 30 to 45 cm
    harvest = "repeat",              -- OMAFRA: several harvests from one planting
    harvestWeeks = 3,
    yieldPerPlant = "a bunch of stems over a few cuts",
    priceCAD = { 3, 3, "bunch (price of a similar green; gai lan wasn't listed)" },
    habit = "Cut the stalks at 15 to 20 cm, just before the flowers open; side shoots regrow. Bolts with stress.",
    pests = { "base.cottontail" },
    friends = {},
    looks = "Thick blue-green stems with flat waxy leaves and small white flower buds on top.",
    sources = { "OMAFRA CropOp, Chinese broccoli: https://www.omafra.gov.on.ca/CropOp/en/spec_veg/brassicas/chinb.html", ASIAN, RABBITS, PRICES },
  },

  ["base.tomato"] = {
    status = "checked",
    name = "Tomato", latin = "Solanum lycopersicum",
    sowing = "transplant",
    daysToHarvest = { 63, 77 },      -- cherry about 63, big heirlooms about 77
    season = "warm",
    frost = "tender",
    water = "medium",
    spacingCm = 60, heightCm = 150, spreadCm = 60,  -- 45 to 90 cm apart, rows 60 to 120 cm
    harvest = "repeat",
    harvestWeeks = 8,                -- 7 to 10 weeks of picking
    yieldPerPlant = "about 3.5 kg",
    priceCAD = { 2, 4, "litre basket (slicing) to pint (cherry)" },
    habit = "Staked or caged, or it sprawls. Planted out after the last frost (late May here). Fruit ripens through late summer until frost.",
    pests = {},                      -- rabbits pass it by; raccoons take ripe fruit (not yet sourced)
    friends = { "base.onion", "base.cilantro" },
    looks = "Bushy plant with jagged hairy leaves; round red fruit in clusters; yellow star flowers.",
    sources = { ON_ZONES, TMU, UMAINE, RABBITS, PRICES },
  },

  ["base.green_bean"] = {
    status = "checked",
    name = "Green bean (bush)", latin = "Phaseolus vulgaris",
    sowing = "direct",
    daysToHarvest = { 50, 60 },
    season = "warm",
    frost = "tender",
    water = "medium",
    spacingCm = 8, heightCm = 50, spreadCm = 30,    -- 5 to 10 cm apart, rows 60 cm
    harvest = "repeat",
    harvestWeeks = 4,
    yieldPerPlant = "about 100 g; about 3.5 kg per 3 m row",
    priceCAD = { 3, 4, "litre basket or 450 g" },
    habit = "Pick often and it keeps flowering. Feeds the soil (fixes nitrogen). Sown mid-May, after frost.",
    pests = { "base.cottontail" },   -- rabbits 'love beans'
    friends = { "base.corn", "base.squash" },
    looks = "Low bushy plant, heart-shaped leaves in threes, slim green pods hanging below.",
    sources = { ON_ZONES, TMU, UMAINE, RABBITS, PRICES, PYO },
  },

  ["base.snow_pea"] = {
    status = "checked",
    name = "Snow pea", latin = "Pisum sativum var. saccharatum",
    sowing = "direct",
    daysToHarvest = { 60, 65 },
    season = "cool",
    frost = "hardy",                 -- one of the first crops sown in Ontario
    water = "medium",
    spacingCm = 4, heightCm = 120, spreadCm = 15,   -- 2.5 to 5 cm apart, rows 45 to 90 cm
    harvest = "repeat",
    harvestWeeks = 4,
    yieldPerPlant = "about 60 g; about 4.5 kg per 3 m row",
    priceCAD = { 4, 4, "heaping pint (about 450 g)" },
    habit = "Climbs with tendrils: needs a trellis. Sown in late April; stops in summer heat. Feeds the soil.",
    pests = { "base.cottontail" },
    friends = { "base.carrot" },
    looks = "Climbing vine with pale-green leaves and curly tendrils; white flowers; flat green pods.",
    sources = { ON_ZONES, TMU, UMAINE, PRICES, PYO },
  },

  ["base.pepper"] = {
    status = "checked",
    name = "Sweet pepper", latin = "Capsicum annuum",
    sowing = "transplant",
    daysToHarvest = { 70, 77 },
    season = "warm",
    frost = "tender",                -- Ontario's 'most tender' group: planted out in June
    water = "medium",
    spacingCm = 45, heightCm = 60, spreadCm = 45,   -- rows 45 to 60 cm
    harvest = "repeat",
    harvestWeeks = 10,
    yieldPerPlant = "6 to 12 peppers",
    priceCAD = { 2, 3, "litre basket (3 to 5 peppers); green cheaper than red" },
    habit = "Slow, loves heat. Green first, red later if left on the plant.",
    pests = {},
    friends = { "base.onion" },
    looks = "Upright bush with glossy oval leaves; blocky peppers turning green to red.",
    sources = { ON_ZONES, TMU, UMAINE, PRICES },
  },

  ["base.onion"] = {
    status = "checked",
    name = "Onion (bulb)", latin = "Allium cepa",
    sowing = "transplant",
    daysToHarvest = { 95, 110 },
    season = "cool",
    frost = "hardy",
    water = "low",
    spacingCm = 8, heightCm = 45, spreadCm = 10,    -- 2.5 to 8 cm apart, rows 30 to 45 cm
    harvest = "once",
    harvestWeeks = nil,
    yieldPerPlant = "1 bulb; 450 g of sets gives 14 to 18 kg",
    priceCAD = { 3, 3, "litre basket (2 to 5 onions)" },
    habit = "Long season. Tops fall over when the bulb is ready; cured bulbs keep for months.",
    pests = {},
    friends = { "base.carrot", "base.tomato" },
    looks = "Hollow blue-green leaves; papery golden bulb half out of the soil.",
    sources = { ON_ZONES, TMU, UMAINE, PRICES },
  },

  ["base.green_onion"] = {
    -- Draft: spacing and height are typical seed-catalogue figures, not yet sourced.
    status = "draft",
    name = "Green onion (bunching onion)", latin = "Allium fistulosum",
    sowing = "transplant",           -- also direct seeded (about 2 weeks longer)
    daysToHarvest = { 49, 63 },
    season = "cool",
    frost = "hardy",
    water = "medium",
    spacingCm = 3, heightCm = 40, spreadCm = 5,
    harvest = "repeat",
    harvestWeeks = 3,
    yieldPerPlant = "a few stems",
    priceCAD = { 3, 3, "bunch of 6 to 8" },
    habit = "Cut above the base and it regrows.",
    pests = {},
    friends = { "base.carrot" },
    looks = "Clumps of straight hollow green stalks with white bases.",
    sources = { ON_ZONES, TMU, PRICES },
  },

  ["base.cilantro"] = {
    -- Draft: spacing and height are typical seed-catalogue figures, not yet sourced.
    status = "draft",
    name = "Cilantro (coriander)", latin = "Coriandrum sativum",
    sowing = "direct",
    daysToHarvest = { 50, 56 },
    season = "cool",
    frost = "half-hardy",
    water = "medium",
    spacingCm = 5, heightCm = 50, spreadCm = 15,
    harvest = "repeat",
    harvestWeeks = 2,                -- short window, so growers sow every few weeks
    yieldPerPlant = "a few cuttings",
    priceCAD = { 3, 3, "bunch (about 60 g)" },
    habit = "Bolts fast in heat and long days; the seeds are the spice coriander.",
    pests = { "base.cottontail" },   -- rabbits 'occasionally' take herbs
    friends = { "base.tomato" },
    looks = "Bright-green lacy leaves like flat parsley; later tall stems with tiny white flowers.",
    sources = { TMU, RABBITS, PRICES },
  },

  ["base.corn"] = {
    -- Draft: days to harvest are a typical seed-catalogue range, not yet sourced.
    status = "draft",
    name = "Sweet corn", latin = "Zea mays var. saccharata",
    sowing = "direct",
    daysToHarvest = { 70, 90 },      -- seed-catalogue range for early to main crop
    season = "warm",
    frost = "tender",
    water = "high",
    spacingCm = 20, heightCm = 200, spreadCm = 40,  -- 15 to 20 cm apart, rows 60 to 90 cm
    harvest = "once",
    harvestWeeks = nil,
    yieldPerPlant = "1 to 2 ears; 20 to 24 ears per 3 m row",
    priceCAD = { 10, 12, "dozen ears (about $1 each)" },
    habit = "Tall. Wind-pollinated, so plant in blocks, not single rows. Raccoons raid it the day before it's ready.",
    pests = { "base.raccoon", "base.striped_skunk", "base.wild_turkey" },
    friends = { "base.green_bean", "base.squash" },
    looks = "Tall stalks with long strap leaves, tassels on top, green-husked ears with silk.",
    sources = { ON_ZONES, UMAINE, PRICES, PYO,
      "UMass Extension, Managing wildlife damage in maturing sweet corn: https://www.umass.edu/agriculture-food-environment/vegetable/fact-sheets/managing-wildlife-damage-in-maturing-sweet-corn",
      "Hinterland Who's Who, Raccoon: https://www.hww.ca/wildlife/mammals/raccoon/" },
  },

  ["base.squash"] = {
    status = "checked",
    name = "Winter squash", latin = "Cucurbita maxima, C. moschata, C. pepo",
    sowing = "transplant",           -- or direct seed (about 84 days)
    daysToHarvest = { 63, 100 },     -- 63 from transplants to 100 for big keepers
    season = "warm",
    frost = "tender",                -- Ontario's 'most tender' group
    water = "medium",
    spacingCm = 180, heightCm = 40, spreadCm = 240, -- hills 180 cm apart, rows 180 to 240 cm
    harvest = "once",
    harvestWeeks = 1,
    yieldPerPlant = "2 to 4 squash (about 4.5 kg per 3 m row)",
    priceCAD = { 3, 4, "each (acorn), or about $4.40 per kg (butternut)" },
    habit = "Vines spread far past their hill. Needs bees to set fruit. Cured squash keep all winter.",
    pests = {},                      -- rabbits pass it by
    friends = { "base.corn", "base.green_bean" },
    looks = "Sprawling vine with huge rough leaves, big yellow flowers, tan or green ribbed squash.",
    sources = { ON_ZONES, TMU, UMAINE, RABBITS, PRICES },
  },
}
