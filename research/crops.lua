-- research/crops.lua: real-world facts about each crop, gathered by Claude
-- (Thea's researcher since 2026-12-06; Gemini did this job before).
-- Not loaded by the game. Claude turns these facts into game numbers in
-- data/crops.lua (see docs/DATA_GUIDE.md for every field and the rules).
-- Keys are the game IDs, so data, sprites and research all match.
--
-- Fallen leaves can decompose into compost for garden soil.
-- University of Minnesota Extension, Composting in home gardens
-- https://extension.umn.edu/garden-and-home/yard-and-garden/gardening-in-minnesota/composting-in-home-gardens
--
-- University of Minnesota Extension, Caterpillars on cole crops
-- https://extension.umn.edu/garden-and-home/yard-and-garden/yard-and-garden-insects/caterpillars-on-cole-crops
-- Cover before egg laying. Check the leaves first for eggs or young caterpillars.
-- University of Minnesota Extension, Extending the growing season
-- https://extension.umn.edu/garden-and-home/yard-and-garden/gardening-in-minnesota/extending-the-growing-season
-- Open covers on flowering squash to allow bee visits. No such step is needed
-- for the leaves or immature flower heads harvested on our cabbage crops.
--
-- Saving seed from green beans, snow peas, tomatoes and peppers:
-- University of Minnesota Extension, Saving vegetable seeds (reviewed 2024)
-- https://extension.umn.edu/planting-and-growing-guides/saving-vegetable-seeds
-- Dry beans and peas in the pod. Take tomato and pepper seeds from fully
-- ripe fruits. Three mornings and six seeds are game values.
--
-- Compost timing and soil benefits in the Garden journal:
-- https://extension.umn.edu/managing-soil-and-nutrients/composting-home-gardens
-- Five warm mornings is the compressed game time.
-- Peas and vining tomatoes, cleaner fruit and less rot with support:
-- https://extension.umn.edu/planting-and-growing-guides/trellises-and-cages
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
local CROPOP = "OMAFRA CropOp (specialty crops in Ontario), "
local FRUIT_TREES = "OMAFRA, Fruit trees in the home garden: https://www.ontario.ca/page/fruit-trees-home-garden"
local STORE_SDSU = "SDSU Extension, Storage life of vegetables (temperature, humidity, storage life): https://extension.sdstate.edu/storage-life-vegetables"
local STORE_UMAINE = "University of Maine Cooperative Extension, Bulletin 4135, Storage conditions for fruits and vegetables: https://extension.umaine.edu/publications/4135e/"
local HERITAGE = "Visit The County, Exploring Prince Edward County's agricultural heritage: https://visitthecounty.com/blog/exploring-prince-edward-countys-agricultural-heritage"

local RUDBECKIA = "Johnny's Selected Seeds, Rudbeckia hirta key growing information (spacing, harvest stage, drought): https://www.johnnyseeds.com/growers-library/flowers/rudbeckia-black-eyed-susan/rudbeckia-hirta-key-growing-information.html"
local SHASTA_NC = "NC State Extension, Leucanthemum x superbum (bloom time, size, cut flower, rabbit resistant): https://plants.ces.ncsu.edu/plants/leucanthemum-x-superbum/"
local SHASTA_IL = "University of Illinois Extension, Shasta daisy (June to September, zones 5 to 9): https://extension.illinois.edu/flowers/shasta-daisy"
local ASTER_NC = "NC State Extension, Symphyotrichum novae-angliae (bloom time, size, monarchs, cutting): https://plants.ces.ncsu.edu/plants/symphyotrichum-novae-angliae/"

-- Perennials (fruit, asparagus, rhubarb, hops, lavender) have one more field:
--   perennial = { firstHarvestYear = 2, lifeYears = 15 }  year 1 = the planting year
-- and daysToHarvest = nil (they crop each year in their season, shown in `habit`).

-- Evidence for the five in-game relationships in data/good_neighbours.lua.
local INTERCROP = "Uvah and Coaker (1984), carrot flies and onion thrips in mixed crops: https://agris.fao.org/search/en/records/65deb2ea0f3e94b9e5d08c14"
local BRASSICA = "University of Minnesota Extension, companion planting: https://extension.umn.edu/planting-and-growing-guides/companion-planting-home-gardens"
local CORN = "USDA National Agricultural Library, The Three Sisters: https://www.nal.usda.gov/collections/stories/three-sisters"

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
    storage = { days = { 150, 180 }, tempC = 0, note = "Topped carrots; 10 to 14 days with green tops on (like beets)." },   -- real days, at tempC
    pests = { "base.cottontail" },   -- game IDs of animals that eat it (see wildlife.lua)
    friends = { "base.onion" },      -- companion plants (game IDs)
    looks = "Feathery bright-green tops; orange tapered root, shoulder shows at the soil.",
    sources = { INTERCROP, ON_ZONES, TMU, UMAINE, RABBITS, PRICES, STORE_SDSU },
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
    storage = { days = { 14, 21 }, tempC = 0, note = "Draft: leafy Chinese cabbage; napa keeps 2 to 3 months but bok choy wilts much sooner. Needs its own source." },   -- real days, at tempC
    pests = { "base.cottontail" },   -- also flea beetles (the main insect pest in Ontario)
    friends = {},
    looks = "Upright rosette of glossy dark-green spoon leaves on thick white stalks.",
    sources = { "OMAFRA CropOp, Bok choy: https://www.omafra.gov.on.ca/CropOp/en/spec_veg/brassicas/bokc.html", ASIAN, TMU, RABBITS, PRICES },
  },

  -- The onion trial measured broccoli. Cauliflower is a related crop, a game extrapolation.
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
    storage = { days = { 14, 21 }, tempC = 0 },   -- real days, at tempC
    pests = { "base.cottontail" },
    friends = { "base.onion" },
    looks = "Big blue-green leaves cupped around a firm creamy-white head.",
    sources = { BRASSICA, ON_ZONES, RABBITS, PRICES, STORE_SDSU },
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
    storage = { days = { 14, 21 }, tempC = 0, note = "Draft: the figure for broccoli, its close cousin." },   -- real days, at tempC
    pests = { "base.cottontail" },
    friends = {},
    looks = "Thick blue-green stems with flat waxy leaves and small white flower buds on top.",
    sources = { "OMAFRA CropOp, Chinese broccoli: https://www.omafra.gov.on.ca/CropOp/en/spec_veg/brassicas/chinb.html", ASIAN, RABBITS, PRICES, STORE_SDSU },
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
    storage = { days = { 4, 7 }, tempC = 13, note = "Firm ripe fruit, kept cool but never cold (cold spoils the flavour)." },   -- real days, at tempC
    pests = {},                      -- rabbits pass it by; raccoons take ripe fruit (not yet sourced)
    friends = { "base.onion", "base.cilantro" },
    looks = "Bushy plant with jagged hairy leaves; round red fruit in clusters; yellow star flowers.",
    sources = { ON_ZONES, TMU, UMAINE, RABBITS, PRICES, STORE_UMAINE },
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
    storage = { days = { 8, 12 }, tempC = 5 },   -- real days, at tempC
    pests = { "base.cottontail" },   -- rabbits 'love beans'
    friends = { "base.corn", "base.squash" },
    looks = "Low bushy plant, heart-shaped leaves in threes, slim green pods hanging below.",
    sources = { CORN, ON_ZONES, TMU, UMAINE, RABBITS, PRICES, PYO, STORE_SDSU },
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
    storage = { days = { 7, 14 }, tempC = 0, note = "The figure for green peas." },   -- real days, at tempC
    pests = { "base.cottontail" },
    friends = { "base.carrot" },
    looks = "Climbing vine with pale-green leaves and curly tendrils; white flowers; flat green pods.",
    sources = { ON_ZONES, TMU, UMAINE, PRICES, PYO, STORE_SDSU },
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
    storage = { days = { 14, 21 }, tempC = 7 },   -- real days, at tempC
    pests = {},
    friends = { "base.onion" },
    looks = "Upright bush with glossy oval leaves; blocky peppers turning green to red.",
    sources = { ON_ZONES, TMU, UMAINE, PRICES, STORE_SDSU },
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
    storage = { days = { 180, 270 }, tempC = 0, note = "Cured dry bulbs, dry air (65% humidity); keep fine at cool room temperature too." },   -- real days, at tempC
    pests = {},
    friends = { "base.carrot", "base.tomato" },
    looks = "Hollow blue-green leaves; papery golden bulb half out of the soil.",
    sources = { INTERCROP, ON_ZONES, TMU, UMAINE, PRICES, STORE_SDSU },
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
    storage = { days = { 21, 28 }, tempC = 0 },   -- real days, at tempC
    pests = {},
    friends = { "base.carrot" },
    looks = "Clumps of straight hollow green stalks with white bases.",
    sources = { ON_ZONES, TMU, PRICES, STORE_SDSU, STORE_UMAINE },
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
    storage = { days = { 14, 14 }, tempC = 0, note = "Draft: a typical figure for leafy herbs; needs its own source." },   -- real days, at tempC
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
    storage = { days = { 4, 8 }, tempC = 0, note = "Sweetness turns to starch fast: pick the morning of market day." },   -- real days, at tempC
    pests = { "base.raccoon", "base.striped_skunk", "base.wild_turkey" },
    friends = { "base.green_bean", "base.squash" },
    looks = "Tall stalks with long strap leaves, tassels on top, green-husked ears with silk.",
    sources = { CORN, ON_ZONES, UMAINE, PRICES, PYO,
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
    storage = { days = { 60, 90 }, tempC = 13, note = "Cured winter squash, dry air; not in a cold, damp cellar." },   -- real days, at tempC
    pests = {},                      -- rabbits pass it by
    friends = { "base.corn", "base.green_bean" },
    looks = "Sprawling vine with huge rough leaves, big yellow flowers, tan or green ribbed squash.",
    sources = { ON_ZONES, TMU, UMAINE, RABBITS, PRICES, STORE_SDSU },
  },

  ----------------------------------------------------------------------------
  -- Wave 2 candidates (docs/catalogue_plan.md), researched 2026-12-06.
  -- Not in the game yet: Hans picks which ones go in.
  ----------------------------------------------------------------------------

  ["base.garlic"] = {
    status = "checked",
    name = "Garlic", latin = "Allium sativum",
    sowing = "direct",               -- cloves planted in autumn, pointed end up
    daysToHarvest = { 245, 280 },    -- autumn planting to the next July
    season = "cool",
    frost = "hardy",                 -- overwinters; hardneck types are the hardiest
    water = "low",
    spacingCm = 10, heightCm = 60, spreadCm = 15,   -- 7 to 12 cm apart, rows 20 cm or more
    harvest = "once",
    harvestWeeks = 1,
    yieldPerPlant = "1 bulb; plus 1 curly scape in June (hardneck)",
    priceCAD = { 3, 5, "bunch of scapes ($3) or cured bulbs ($5 per 225 g)" },
    habit = "Planted in autumn, sleeps under snow, harvested next July when a third to a half of the leaves brown. Snap off the scapes or the bulbs are up to 30% smaller. Cure before storing; hardnecks keep about 4 months, softnecks 8.",
    pests = {},
    friends = { "base.carrot", "base.tomato" },
    looks = "Flat blue-green leaves in a fan; hardnecks send up a looping curly scape; white papery bulb.",
    sources = { "OMAFRA, Garlic production: https://www.ontario.ca/page/garlic-production", TMU, PRICES },
  },

  ["base.potato"] = {
    -- Draft: frost class, water and height are typical figures, not yet sourced.
    status = "draft",
    name = "Potato", latin = "Solanum tuberosum",
    sowing = "direct",               -- seed potatoes (pieces with eyes), not seeds
    daysToHarvest = { 56, 100 },     -- 56 for new potatoes; main crop when the tops die
    season = "cool",
    frost = "half-hardy",
    water = "medium",
    spacingCm = 25, heightCm = 60, spreadCm = 45,   -- 20 to 30 cm apart, rows 75 to 90 cm
    harvest = "once",
    harvestWeeks = 1,
    yieldPerPlant = "about 1 kg (2.3 kg of seed potatoes gives about 23 kg)",
    priceCAD = { 3, 3, "litre basket (about 450 g)" },
    habit = "Hilled with soil as it grows so tubers stay dark (green potatoes are bitter). Dig when the tops die back.",
    pests = {},
    friends = { "base.green_bean", "base.corn" },
    looks = "Bushy dark-green plant, small white or purple star flowers; knobbly tan tubers underground.",
    sources = { TMU, UMAINE, PRICES },
  },

  ["base.lettuce"] = {
    -- Draft: frost, water, spacing and height are typical figures.
    status = "draft",
    name = "Lettuce", latin = "Lactuca sativa",
    sowing = "transplant",
    daysToHarvest = { 42, 50 },
    season = "cool",
    frost = "half-hardy",
    water = "high",
    spacingCm = 25, heightCm = 20, spreadCm = 25,
    harvest = "once",
    harvestWeeks = 2,
    yieldPerPlant = "1 head",
    priceCAD = { 3, 3, "per 450 g (about one head)" },
    habit = "Bolts and turns bitter in summer heat; best in spring and autumn.",
    pests = { "base.cottontail" },
    friends = { "base.carrot", "base.radish" },
    looks = "Loose rosette of frilly bright-green or red-tinged leaves.",
    sources = { TMU, RABBITS, PRICES },
  },

  ["base.spinach"] = {
    -- Draft: frost and water are typical figures.
    status = "draft",
    name = "Spinach", latin = "Spinacia oleracea",
    sowing = "direct",
    daysToHarvest = { 28, 45 },
    season = "cool",
    frost = "hardy",
    water = "medium",
    spacingCm = 9, heightCm = 20, spreadCm = 15,    -- 8 to 10 cm apart, rows 30 to 45 cm
    harvest = "repeat",
    harvestWeeks = 3,
    yieldPerPlant = "a handful of leaves; 2 kg per 3 m row",
    priceCAD = { 6, 6, "bag of about 225 g" },
    habit = "Fast; bolts as days get long in June. Sow early spring and again in late summer.",
    pests = { "base.cottontail" },
    friends = { "base.radish" },
    looks = "Low rosette of glossy dark-green crinkled leaves.",
    sources = { TMU, UMAINE, PRICES, RABBITS },
  },

  ["base.kale"] = {
    -- Draft: days, spacing and height are typical seed-catalogue figures.
    status = "draft",
    name = "Kale", latin = "Brassica oleracea var. sabellica",
    sowing = "transplant",
    daysToHarvest = { 50, 65 },
    season = "cool",
    frost = "hardy",                 -- cabbage family: among the first planted in Ontario
    water = "medium",
    spacingCm = 40, heightCm = 60, spreadCm = 45,
    harvest = "repeat",
    harvestWeeks = 16,               -- pick lower leaves from summer to late autumn
    yieldPerPlant = "a bunch a week",
    priceCAD = { 3, 3, "bunch (about 340 g)" },
    habit = "Pick the lower leaves and it keeps growing upward. Sweeter after frost; lasts into November.",
    pests = { "base.cottontail" },
    friends = { "base.onion" },
    looks = "Upright stalk with ruffled blue-green or purple leaves, like a small palm tree late in the year.",
    sources = { ON_ZONES, PRICES, RABBITS },
  },

  ["base.cabbage"] = {
    -- Draft: water is a typical figure; frost class is from Ontario's tables.
    status = "draft",
    name = "Cabbage", latin = "Brassica oleracea var. capitata",
    sowing = "transplant",
    daysToHarvest = { 63, 90 },
    season = "cool",
    frost = "hardy",
    water = "high",
    spacingCm = 38, heightCm = 35, spreadCm = 60,   -- 30 to 45 cm apart, rows 60 to 90 cm
    harvest = "once",
    harvestWeeks = 4,
    yieldPerPlant = "1 head, 0.3 to 1.4 kg",
    priceCAD = { 3, 3, "head" },
    habit = "Heads split if a heavy rain follows a dry spell. Keeps for months in a cold cellar.",
    pests = { "base.cottontail" },
    friends = { "base.onion", "base.dill" },
    looks = "Round firm pale-green head wrapped in wide blue-green outer leaves.",
    sources = { ON_ZONES, TMU, UMAINE, PRICES },
  },

  ["base.napa_cabbage"] = {
    status = "checked",
    name = "Napa cabbage", latin = "Brassica rapa subsp. pekinensis",
    sowing = "transplant",
    daysToHarvest = { 55, 95 },
    season = "cool",
    frost = "hardy",                 -- OMAFRA: tolerates mild frosts
    water = "high",
    spacingCm = 28, heightCm = 40, spreadCm = 35,   -- 25 to 30 cm apart, rows 45 to 60 cm
    harvest = "once",
    harvestWeeks = nil,
    yieldPerPlant = "1 tall head",
    priceCAD = { 3, 3, "per 450 g (price of bok choy; napa wasn't listed)" },
    habit = "Bolts after a cold snap early on, or with big temperature swings. Late-summer plantings do best.",
    pests = { "base.cottontail" },
    friends = {},
    looks = "Tall barrel-shaped head of crinkly pale-green leaves with wide white ribs.",
    sources = { CROPOP .. "Chinese cabbage: https://www.omafra.gov.on.ca/CropOp/en/spec_veg/brassicas/chinc.html", ASIAN, PRICES },
  },

  ["base.beet"] = {
    -- Draft: frost and water are typical figures.
    status = "draft",
    name = "Beet", latin = "Beta vulgaris",
    sowing = "direct",
    daysToHarvest = { 49, 60 },
    season = "cool",
    frost = "half-hardy",
    water = "medium",
    spacingCm = 6, heightCm = 35, spreadCm = 15,    -- 5 to 8 cm apart, rows 30 to 45 cm
    harvest = "once",
    harvestWeeks = 5,
    yieldPerPlant = "1 root; 4.5 kg per 3 m row",
    priceCAD = { 4, 4, "bunch with greens (about 700 g)" },
    habit = "Each 'seed' is a cluster that sprouts several plants, so beets need thinning. The greens are eaten too.",
    pests = { "base.cottontail" },
    friends = { "base.onion", "base.lettuce" },
    looks = "Red-veined green leaves on red stems; round deep-red root at the soil line.",
    sources = { TMU, UMAINE, PRICES },
  },

  ["base.radish"] = {
    -- Draft: frost and water are typical figures.
    status = "draft",
    name = "Radish", latin = "Raphanus sativus",
    sowing = "direct",
    daysToHarvest = { 21, 30 },      -- the fastest crop on the list
    season = "cool",
    frost = "hardy",
    water = "medium",
    spacingCm = 3, heightCm = 15, spreadCm = 5,
    harvest = "once",
    harvestWeeks = 1,
    yieldPerPlant = "1 small root",
    priceCAD = { 3, 3, "bunch (about 450 g)" },
    habit = "Ready in three weeks; goes woody and hot if left. Gardeners sow it with slow carrots to mark the row.",
    pests = {},
    friends = { "base.carrot", "base.lettuce", "base.spinach" },
    looks = "Small rough green leaves; round bright-red root with a white tip.",
    sources = { TMU, PRICES },
  },

  ["base.cucumber"] = {
    -- Draft: frost and water are typical figures (squash family = most tender).
    status = "draft",
    name = "Cucumber", latin = "Cucumis sativus",
    sowing = "transplant",
    daysToHarvest = { 42, 60 },
    season = "warm",
    frost = "tender",
    water = "high",
    spacingCm = 120, heightCm = 30, spreadCm = 150, -- hills 120 cm apart, or trellised
    harvest = "repeat",
    harvestWeeks = 10,
    yieldPerPlant = "about 10 cucumbers",
    priceCAD = { 1, 3, "each (slicing) or litre basket (pickling)" },
    habit = "Vines climb a trellis or sprawl. Pick small and often or the plant stops. Needs bees.",
    pests = {},
    friends = { "base.corn", "base.dill" },
    looks = "Rough hairy vine with yellow flowers and curly tendrils; long dark-green bumpy fruit.",
    sources = { TMU, UMAINE, PRICES },
  },

  ["base.zucchini"] = {
    -- Draft: frost and water are typical figures (squash family = most tender).
    status = "draft",
    name = "Zucchini (summer squash)", latin = "Cucurbita pepo",
    sowing = "transplant",
    daysToHarvest = { 42, 55 },
    season = "warm",
    frost = "tender",
    water = "medium",
    spacingCm = 120, heightCm = 60, spreadCm = 120,
    harvest = "repeat",
    harvestWeeks = 10,
    yieldPerPlant = "lots: about 7 kg per 3 m row",
    priceCAD = { 4, 4, "per kg" },
    habit = "A bush, not a vine. Famous for giving too much: a zucchini missed for two days becomes a club. Needs bees.",
    pests = {},
    friends = { "base.corn", "base.green_bean" },
    looks = "Big bushy plant with huge spotted leaves, bright orange-yellow flowers, glossy dark-green fruit.",
    sources = { TMU, UMAINE, PRICES },
  },

  ["base.pumpkin"] = {
    -- Draft: days to harvest are a typical seed-catalogue range.
    status = "draft",
    name = "Pumpkin", latin = "Cucurbita pepo",
    sowing = "direct",
    daysToHarvest = { 90, 120 },
    season = "warm",
    frost = "tender",                -- Ontario's 'most tender' group
    water = "medium",
    spacingCm = 120, heightCm = 50, spreadCm = 300, -- hills 120 cm apart, rows 90 cm
    harvest = "once",
    harvestWeeks = 1,
    yieldPerPlant = "4 to 6 pumpkins",
    priceCAD = { 10, 20, "each (pick-your-own; giants $20)" },
    habit = "Vines run far. Needs bees. Ripe when the shell is hard and the stem corky; harvest before hard frost.",
    pests = { "base.raccoon" },      -- not yet sourced
    friends = { "base.corn", "base.green_bean" },
    looks = "Sprawling vine with huge leaves; round ribbed orange pumpkin with a thick green stem.",
    sources = { ON_ZONES, UMAINE, PYO },
  },

  ["base.basil"] = {
    -- Draft: frost, water and spacing are typical figures.
    status = "draft",
    name = "Basil", latin = "Ocimum basilicum",
    sowing = "transplant",
    daysToHarvest = { 60, 65 },
    season = "warm",
    frost = "tender",                -- blackens at the first touch of frost
    water = "medium",
    spacingCm = 25, heightCm = 45, spreadCm = 25,
    harvest = "repeat",
    harvestWeeks = 5,
    yieldPerPlant = "a bunch every week or two",
    priceCAD = { 3, 3, "bunch (about 60 g)" },
    habit = "Pinch the tips and the flowers so it keeps making leaves.",
    pests = {},
    friends = { "base.tomato", "base.pepper" },
    looks = "Bushy herb with shiny bright-green cupped leaves; small white flower spikes.",
    sources = { TMU, PRICES, CROPOP .. "Basil: https://omafra.gov.on.ca/CropOp/en/herbs/culinary/basil.html" },
  },

  ["base.dill"] = {
    -- Draft: frost and water are typical figures.
    status = "draft",
    name = "Dill", latin = "Anethum graveolens",
    sowing = "direct",
    daysToHarvest = { 45, 55 },
    season = "cool",
    frost = "half-hardy",
    water = "medium",
    spacingCm = 15, heightCm = 90, spreadCm = 25,
    harvest = "repeat",
    harvestWeeks = 2,
    yieldPerPlant = "a few cuttings, then seed heads",
    priceCAD = { 3, 3, "bunch (about 60 g)" },
    habit = "Flowers fast in heat; the yellow umbrella flowers feed hoverflies and wasps that eat pests. Black swallowtail caterpillars feed on it.",
    pests = {},
    friends = { "base.cabbage", "base.cucumber" },
    looks = "Tall feathery blue-green leaves; flat umbrellas of tiny yellow flowers.",
    sources = { TMU, PRICES },
  },

  ["base.yu_choy"] = {
    status = "checked",
    name = "Yu choy (choy sum)", latin = "Brassica rapa subsp. chinensis var. parachinensis",
    sowing = "direct",
    daysToHarvest = { 40, 45 },
    season = "cool",
    frost = "hardy",
    water = "medium",
    spacingCm = 15, heightCm = 30, spreadCm = 20,
    harvest = "once",
    harvestWeeks = 3,
    yieldPerPlant = "1 bunch",
    priceCAD = { 3, 3, "bunch" },
    habit = "Picked as tender stems with small yellow flower buds just opening. Quick; sow every few weeks.",
    pests = { "base.cottontail" },
    friends = {},
    looks = "Slim green stems, oval leaves and clusters of little yellow flowers.",
    sources = { TMU, ASIAN, PRICES },
  },

  ["base.daikon"] = {
    status = "checked",
    name = "Daikon (Asian radish)", latin = "Raphanus sativus var. longipinnatus",
    sowing = "direct",
    daysToHarvest = { 50, 80 },
    season = "cool",
    frost = "hardy",                 -- OMAFRA: tolerates frost
    water = "medium",
    spacingCm = 12, heightCm = 40, spreadCm = 30,   -- 5 to 20 cm apart, rows 30 to 40 cm
    harvest = "once",
    harvestWeeks = 2,
    yieldPerPlant = "1 long root",
    priceCAD = { 4, 4, "per 450 g" },
    habit = "Hot dry weather and long days hurt it; some kinds bolt. Best sown in late summer for autumn. Its deep root breaks up hard soil.",
    pests = {},
    friends = {},
    looks = "Big rough leaves; long fat white root pushing up out of the soil.",
    sources = { CROPOP .. "Oriental radish: https://www.omafra.gov.on.ca/CropOp/en/spec_veg/root_tuber_veg/orad.html", ASIAN, PRICES },
  },

  ["base.edamame"] = {
    status = "checked",
    name = "Edamame (green soybean)", latin = "Glycine max",
    sowing = "direct",
    daysToHarvest = { 65, 120 },
    season = "warm",
    frost = "tender",                -- OMAFRA: sensitive to cold
    water = "medium",
    spacingCm = 15, heightCm = 60, spreadCm = 30,   -- 10 to 20 cm apart
    harvest = "once",
    harvestWeeks = 1,
    yieldPerPlant = "a handful of fuzzy pods",
    priceCAD = { 3, 4, "litre basket (price of beans; edamame wasn't listed)" },
    habit = "Sown early May to early June. Picked while pods are green, plump and tight. Feeds the soil.",
    pests = { "base.cottontail" },
    friends = { "base.corn" },
    looks = "Bushy plant with fuzzy leaves in threes; fuzzy green pods in clusters along the stem.",
    sources = { CROPOP .. "Edamame: https://www.omafra.gov.on.ca/CropOp/en/spec_veg/pea_bean/edam.html", PRICES },
  },

  ["base.long_bean"] = {
    status = "checked",
    name = "Yard-long bean", latin = "Vigna unguiculata subsp. sesquipedalis",
    sowing = "direct",
    daysToHarvest = { 60, 80 },
    season = "warm",
    frost = "tender",
    water = "medium",
    spacingCm = 25, heightCm = 250, spreadCm = 40,  -- 15 to 40 cm apart; climbs
    harvest = "repeat",
    harvestWeeks = 6,
    yieldPerPlant = "many pods",
    priceCAD = { 3, 4, "bundle (price of beans; long beans weren't listed)" },
    habit = "Climbs: needs a trellis. Picked every 1 to 3 days. Sold tied in bundles.",
    pests = { "base.cottontail" },
    friends = { "base.corn" },
    looks = "Tall twining vine, pale purple flowers, pencil-thin green pods 30 to 50 cm long hanging in pairs.",
    sources = { CROPOP .. "Yard long bean: https://omafra.gov.on.ca/CropOp/en/spec_veg/pea_bean/yard.html", PRICES },
  },

  ["base.garlic_chives"] = {
    -- Draft: no Ontario source yet; typical herb-garden figures.
    status = "draft",
    name = "Garlic chives (gau choy)", latin = "Allium tuberosum",
    sowing = "transplant",
    daysToHarvest = { 80, 100 },     -- first cut; afterwards every few weeks
    season = "cool",
    frost = "hardy",                 -- perennial clump
    water = "medium",
    spacingCm = 20, heightCm = 40, spreadCm = 20,
    harvest = "repeat",
    harvestWeeks = 16,
    yieldPerPlant = "a bunch every 3 or 4 weeks",
    priceCAD = { 3, 3, "bunch (price of chives)" },
    habit = "Comes back every year. Cut to the base and it regrows. White starry flowers in late summer; it self-seeds.",
    pests = {},
    friends = { "base.carrot", "base.tomato" },
    looks = "Clump of flat grass-like green leaves; round heads of small white star flowers.",
    sources = { PRICES, ASIAN },
  },

  ["base.shiso"] = {
    status = "checked",
    name = "Shiso (perilla)", latin = "Perilla frutescens",
    sowing = "transplant",
    daysToHarvest = { 55, 65 },
    season = "warm",
    frost = "half-hardy",            -- OMAFRA: only light frosts
    water = "medium",
    spacingCm = 22, heightCm = 60, spreadCm = 30,   -- 15 to 30 cm apart, rows 30 to 45 cm
    harvest = "repeat",
    harvestWeeks = 8,
    yieldPerPlant = "leaves picked many times",
    priceCAD = { 3, 3, "bunch (price of other herbs)" },
    habit = "Seeds need light to sprout (don't bury them). Leaves wilt fast after picking. Self-seeds.",
    pests = {},
    friends = {},
    looks = "Bushy herb with jagged, crinkled leaves, green or deep purple-red.",
    sources = { CROPOP .. "Perilla: https://omafra.gov.on.ca/CropOp/en/herbs/culinary/peril.html", PRICES },
  },

  -- Fruit and perennials ------------------------------------------------------

  ["base.strawberry"] = {
    status = "checked",
    name = "Strawberry (June-bearing)", latin = "Fragaria x ananassa",
    sowing = "transplant",
    daysToHarvest = nil,
    perennial = { firstHarvestYear = 2, lifeYears = 4 },
    season = "cool",
    frost = "hardy",                 -- plants overwinter under straw; blossoms need frost cover
    water = "medium",
    spacingCm = 50, heightCm = 20, spreadCm = 40,   -- 45 to 60 cm apart, rows 90 to 120 cm
    harvest = "repeat",
    harvestWeeks = 3,
    yieldPerPlant = "about 2 kg per metre of row",
    priceCAD = { 5, 6, "pint (approximate)" },
    habit = "Pick off the flowers in the planting year; berries come in June the next year for about 3 weeks. Sends out runners that root new plants. Straw on top for winter after a few light frosts.",
    pests = { "base.wild_turkey" },  -- turkeys take berries (Cornell)
    friends = { "base.spinach", "base.garlic" },
    looks = "Low clumps of toothed leaves in threes, white flowers, bright red berries with seeds on the outside.",
    sources = { "OMAFRA, Growing strawberries in home gardens: https://www.ontario.ca/page/growing-strawberries-home-gardens", "Cornell Cooperative Extension, Wild turkey fact sheet: https://www.maine.gov/DACF/php/gotpests/othercritters/factsheets/turkey-cornell.pdf" },
  },

  ["base.asparagus"] = {
    status = "checked",
    name = "Asparagus", latin = "Asparagus officinalis",
    sowing = "transplant",           -- crowns
    daysToHarvest = nil,
    perennial = { firstHarvestYear = 2, lifeYears = 20 },
    season = "cool",
    frost = "hardy",
    water = "medium",
    spacingCm = 45, heightCm = 150, spreadCm = 60,  -- rows 90 to 120 cm
    harvest = "repeat",
    harvestWeeks = 7,                -- 6 to 8 weeks each spring once established
    yieldPerPlant = "about 6 spears a picking",
    priceCAD = { 4, 4, "bunch (about 225 g)" },
    habit = "First spring after planting crowns: about 10 days of picking only; then 6 to 8 weeks every May and June for 15 to 20 years. Left alone, spears grow into tall feathery ferns. Ontario grows about three quarters of Canada's asparagus.",
    pests = {},
    friends = { "base.tomato" },
    looks = "Green spears with purple-tinged tips poking out of bare soil; later tall airy ferns with red berries.",
    sources = { "Agriculture and Agri-Food Canada, Crop profile for asparagus in Canada, 2024: https://agriculture.canada.ca/en/science/agriculture-and-agri-food-research-centres/pest-management-centre/pesticide-risk-reduction-pest-management-centre/crop-profiles/crop-profile-asparagus-canada-2024", UMAINE, PRICES },
  },

  ["base.rhubarb"] = {
    status = "checked",
    name = "Rhubarb", latin = "Rheum rhabarbarum",
    sowing = "transplant",           -- crowns
    daysToHarvest = nil,
    perennial = { firstHarvestYear = 3, lifeYears = 15 },
    season = "cool",
    frost = "hardy",
    water = "medium",
    spacingCm = 90, heightCm = 60, spreadCm = 90,
    harvest = "repeat",
    harvestWeeks = 8,                -- spring until the end of June
    yieldPerPlant = "several bunches of stalks a spring",
    priceCAD = { 4, 4, "bunch (about 450 g)" },
    habit = "Wait two seasons before pulling stalks. Only the stalks are eaten: the leaves are poisonous. Cut off flower stalks as soon as they show.",
    pests = {},
    friends = {},
    looks = "Huge crinkled green leaves on thick red-and-green stalks; tall cream flower plumes if left.",
    sources = { "University of Minnesota Extension, Growing rhubarb in home gardens: https://extension.umn.edu/vegetables/growing-rhubarb-home-gardens", PRICES },
  },

  ["base.raspberry"] = {
    status = "checked",
    name = "Raspberry (red)", latin = "Rubus idaeus",
    sowing = "transplant",
    daysToHarvest = nil,
    perennial = { firstHarvestYear = 2, lifeYears = 10 },
    season = "cool",
    frost = "hardy",
    water = "medium",
    spacingCm = 60, heightCm = 150, spreadCm = 60,  -- rows 2 to 2.5 m apart
    harvest = "repeat",
    harvestWeeks = 3,
    yieldPerPlant = "4 to 5 L per metre of row (very good)",
    priceCAD = { 4, 6, "half pint" },
    habit = "Each cane lives two years: grows the first, fruits the second, then dies. Summer kinds fruit in July; fall kinds add a crop from late August. Small crop in year 2, full in year 3. Spreads by root suckers.",
    pests = {},
    friends = {},
    looks = "Thorny arching canes with toothed leaves; soft red berries that pull off leaving a hollow core.",
    sources = { "OMAFRA, Growing raspberries and blackberries in home gardens: https://www.ontario.ca/page/growing-raspberries-and-blackberries-home-gardens", PYO },
  },

  ["base.apple"] = {
    -- Draft: years to bearing and harvest months are typical figures.
    status = "draft",
    name = "Apple", latin = "Malus domestica",
    sowing = "transplant",
    daysToHarvest = nil,
    perennial = { firstHarvestYear = 4, lifeYears = 50 },
    season = "cool",
    frost = "hardy",
    water = "medium",
    spacingCm = 400, heightCm = 400, spreadCm = 400,   -- semi-dwarf; dwarf trees are a quarter full size
    harvest = "once",
    harvestWeeks = 4,                -- late August to October, depending on the kind
    yieldPerPlant = "about what a family eats fresh, plus extra to store",
    priceCAD = { 4, 6, "litre basket (about 450 g)" },
    habit = "Needs a second apple kind (or a crabapple) nearby to pollinate. Dwarf trees bear sooner. By 1911 the County had about 4,000 hectares of orchards and its own cider mills.",
    pests = { "base.raccoon", "base.wild_turkey" },
    friends = {},
    looks = "Round-crowned tree, pink-white blossoms in May, red or green apples in autumn.",
    sources = { FRUIT_TREES, HERITAGE, PRICES },
  },

  ["base.pear"] = {
    -- Draft: years to bearing and harvest months are typical figures.
    status = "draft",
    name = "Pear", latin = "Pyrus communis",
    sowing = "transplant",
    daysToHarvest = nil,
    perennial = { firstHarvestYear = 5, lifeYears = 75 },
    season = "cool",
    frost = "hardy",
    water = "medium",
    spacingCm = 600, heightCm = 600, spreadCm = 450,   -- usually on full-size roots
    harvest = "once",
    harvestWeeks = 3,
    yieldPerPlant = "about what a family eats fresh, plus extra",
    priceCAD = { 6, 6, "litre basket" },
    habit = "Needs a second pear kind to pollinate. Picked hard and ripened indoors.",
    pests = { "base.raccoon" },
    friends = {},
    looks = "Tall upright tree, white blossoms, green-yellow teardrop pears.",
    sources = { FRUIT_TREES, PRICES },
  },

  ["base.sour_cherry"] = {
    -- Draft: years to bearing, size and harvest month are typical figures.
    status = "draft",
    name = "Sour cherry", latin = "Prunus cerasus",
    sowing = "transplant",
    daysToHarvest = nil,
    perennial = { firstHarvestYear = 4, lifeYears = 25 },
    season = "cool",
    frost = "hardy",
    water = "medium",
    spacingCm = 450, heightCm = 450, spreadCm = 450,
    harvest = "once",
    harvestWeeks = 2,                -- July
    yieldPerPlant = "enough for pies and jam",
    priceCAD = { 5, 6, "pint (approximate)" },
    habit = "Self-fruitful: one tree is enough. Birds race you for the cherries.",
    pests = {},
    friends = {},
    looks = "Small rounded tree, white blossoms, glossy bright-red cherries on long stems.",
    sources = { FRUIT_TREES, PRICES },
  },

  ["base.grape"] = {
    -- Draft: growing numbers are typical figures; the County facts are sourced.
    status = "draft",
    name = "Grape (wine)", latin = "Vitis vinifera",
    sowing = "transplant",
    daysToHarvest = nil,
    perennial = { firstHarvestYear = 3, lifeYears = 40 },
    season = "warm",
    frost = "half-hardy",            -- County growers often bury the vines for winter (not yet sourced)
    water = "low",
    spacingCm = 120, heightCm = 180, spreadCm = 120,
    harvest = "once",
    harvestWeeks = 3,                -- September and October
    yieldPerPlant = "a few kg of clusters",
    priceCAD = { 6, 6, "litre basket (table grapes)" },
    habit = "Trained along wires. The County is a cool wine region on limestone soil, best known for Chardonnay, Pinot Noir, Pinot Gris and Cabernet Franc.",
    pests = { "base.raccoon", "base.wild_turkey" },
    friends = {},
    looks = "Twisting woody vine on wires; lobed leaves; hanging clusters of small green or blue-black grapes.",
    sources = { "VQA Ontario, Prince Edward County appellation: https://vqaontario.ca/regions/prince-edward-county", "Cornell Cooperative Extension, Wild turkey fact sheet: https://www.maine.gov/DACF/php/gotpests/othercritters/factsheets/turkey-cornell.pdf", PRICES },
  },

  ["base.elderberry"] = {
    status = "checked",
    name = "Elderberry", latin = "Sambucus canadensis",
    sowing = "transplant",
    daysToHarvest = nil,
    perennial = { firstHarvestYear = 3, lifeYears = 15 },
    season = "warm",
    frost = "hardy",                 -- native shrub
    water = "high",
    spacingCm = 150, heightCm = 300, spreadCm = 200,
    harvest = "once",
    harvestWeeks = 4,                -- mid-August to mid-September
    yieldPerPlant = "5.5 to 6.8 kg at 3 to 4 years",
    priceCAD = { 5, 6, "pint (approximate)" },
    habit = "Native shrub. Flat white flower heads in early summer, then purple-black berry clusters that ripen over 5 to 15 days. Two kinds nearby give more fruit.",
    pests = {},
    friends = {},
    looks = "Leafy shrub with flat lacy white flower plates; drooping clusters of tiny dark purple berries.",
    sources = { "OMAFRA, Growing elderberries in home gardens: https://www.ontario.ca/page/growing-elderberries-home-gardens" },
  },

  ["base.haskap"] = {
    status = "checked",
    name = "Haskap", latin = "Lonicera caerulea",
    sowing = "transplant",
    daysToHarvest = nil,
    perennial = { firstHarvestYear = 3, lifeYears = 30 },
    season = "cool",
    frost = "hardy",                 -- blossoms survive below -6 C
    water = "medium",
    spacingCm = 130, heightCm = 150, spreadCm = 120,
    harvest = "once",
    harvestWeeks = 3,                -- late June to mid-July: the first fruit of the year
    yieldPerPlant = "a few kg (not given)",
    priceCAD = nil,                  -- no price found
    habit = "Very cold-hardy honeysuckle. Needs a pollinator kind nearby (1 for every 8). Birds can take most of the crop without netting.",
    pests = {},
    friends = {},
    looks = "Rounded shrub with soft oval leaves; dusty blue oblong berries.",
    sources = { CROPOP .. "Haskap: https://omafra.gov.on.ca/CropOp/en/spec_fruit/berries/hask.html" },
  },

  ["base.hops"] = {
    status = "checked",
    name = "Hops", latin = "Humulus lupulus",
    sowing = "transplant",
    daysToHarvest = nil,
    perennial = { firstHarvestYear = 2, lifeYears = 15 },
    season = "warm",
    frost = "hardy",
    water = "medium",
    spacingCm = 100, heightCm = 600, spreadCm = 60,  -- climbs a 5.5 to 6.5 m trellis
    harvest = "once",
    harvestWeeks = 1,                -- a 5 to 10 day window, 120 to 150 days into the season
    yieldPerPlant = "baskets of papery cones",
    priceCAD = nil,                  -- sold to brewers; no farm-stand price
    habit = "Climbing bines need a very tall trellis. The County grew barley and hops for American brewers in the 'Barley Days' (1860 to 1890).",
    pests = {},
    friends = {},
    looks = "Twining vine with rough three-lobed leaves; hanging pale-green papery cones.",
    sources = { CROPOP .. "Hops: https://www.omafra.gov.on.ca/CropOp/en/herbs/hops/hops.html", HERITAGE },
  },

  ["base.lavender"] = {
    status = "checked",
    name = "Lavender", latin = "Lavandula angustifolia",
    sowing = "transplant",
    daysToHarvest = nil,
    perennial = { firstHarvestYear = 2, lifeYears = 10 },
    season = "warm",
    frost = "hardy",                 -- English lavender is hardy to zone 5
    water = "low",
    spacingCm = 60, heightCm = 50, spreadCm = 60,
    harvest = "once",
    harvestWeeks = 4,                -- mid-June to late July
    yieldPerPlant = "a few bunches",
    priceCAD = { 3, 3, "bunch (about 60 g)" },
    habit = "English lavender survives Ontario winters; the County has lavender farms. Bees love it.",
    pests = {},
    friends = {},
    looks = "Silvery-green mound with tall stems of tiny purple flowers.",
    sources = { "OMAFRA, Growing lavender in Ontario: https://www.ontario.ca/page/growing-lavender-ontario-introduction-prospective-growers", PRICES },
  },

  -- Cut flowers (2026-12-22). Drafts: days to harvest, vase life and prices are
  -- typical figures from memory, not sourced yet (Hans may know better ones).
  ["base.shasta_daisy"] = {
    status = "draft",
    name = "Shasta daisy", latin = "Leucanthemum x superbum",
    sowing = "transplant",
    daysToHarvest = { 70, 80 },      -- from setting out a good-sized plant
    season = "cool", frost = "hardy", water = "medium",
    spacingCm = 45, heightCm = 90, spreadCm = 60,
    harvest = "repeat", harvestWeeks = 8,      -- blooms June to August or September
    habit = "Perennial (zones 5 to 9). Cutting the blooms keeps more coming. Hates wet winter soil.",
    storage = { days = { 7, 10 }, tempC = 2, note = "Vase life, a typical figure." },
    pests = {}, friends = {},
    looks = "White petals round a yellow button, one to a stem, over dark toothed leaves.",
    sources = { SHASTA_NC, SHASTA_IL },
  },

  ["base.black_eyed_susan"] = {
    status = "draft",
    name = "Black-eyed Susan", latin = "Rudbeckia hirta",
    sowing = "transplant",
    daysToHarvest = { 75, 90 },
    season = "warm", frost = "hardy", water = "low",   -- heat and drought tolerant once established
    spacingCm = 38, heightCm = 70, spreadCm = 40,      -- 30 to 45 cm apart
    harvest = "repeat", harvestWeeks = 8,
    habit = "A meadow wildflower usually grown as an annual for cutting. Cut before the blooms are fully open.",
    storage = { days = { 7, 10 }, tempC = 2, note = "Vase life, a typical figure." },
    pests = {}, friends = {},
    looks = "Golden petals round a dark brown cone; rough hairy leaves and stems.",
    sources = { RUDBECKIA },
  },

  ["base.new_england_aster"] = {
    status = "draft",
    name = "New England aster", latin = "Symphyotrichum novae-angliae",
    sowing = "transplant",
    daysToHarvest = { 90, 110 },
    season = "cool", frost = "hardy", water = "medium",
    spacingCm = 60, heightCm = 130, spreadCm = 60,
    harvest = "repeat", harvestWeeks = 6,      -- blooms August to October
    habit = "Perennial (zones 4 to 8). Late nectar for bees and migrating monarchs.",
    storage = { days = { 5, 8 }, tempC = 2, note = "Vase life, a typical figure." },
    pests = {}, friends = {},
    looks = "Tall leafy clumps topped with purple many-petalled daisies with yellow middles.",
    sources = { ASTER_NC },
  },
}

-- Plant families and rotation. Related crops share pests, diseases and
-- nutrient needs. Growers aim for three or four years between relatives.
-- The game counts harvests instead of years because a game year is short.
-- https://hort.extension.wisc.edu/articles/using-crop-rotation-home-vegetable-garden-0/
-- NC State Extension Plant Toolbox. Cilantro (carrot family, Apiaceae):
-- https://plants.ces.ncsu.edu/plants/coriandrum-sativum/
-- Bok choy and gai lan (mustards, Brassicaceae):
-- https://plants.ces.ncsu.edu/plants/brassica-rapa-chinensis-group/
-- https://plants.ces.ncsu.edu/plants/brassica-oleracea-kai-lan-chinese-kale-group/
-- All three cut flowers are in the daisy family (Asteraceae):
-- https://plants.ces.ncsu.edu/plants/leucanthemum-x-superbum/
-- https://plants.ces.ncsu.edu/plants/rudbeckia-hirta/
-- https://plants.ces.ncsu.edu/plants/symphyotrichum-novae-angliae/

-- Cabbage caterpillars feed beneath leaves. Hand removal and barriers:
-- https://www.udel.edu/academics/colleges/canr/cooperative-extension/fact-sheets/non-chemical-pest-control-brassicas/
-- Directed water for aphids, and flowering plants for lady beetles:
-- https://extension.oregonstate.edu/news/dont-panic-manage-garden-pests-smart-safe-strategies
-- Black-eyed Susan is among the asters recommended to attract predators:
-- https://s3.wp.wsu.edu/uploads/sites/2079/2014/02/VegGardenDesign.pdf#page=2
-- New England aster attracts lady beetles (University of Delaware, p. 12):
-- https://www.udel.edu/content/dam/udelImages/canr/pdfs/extension/environmental-stewardship/lawn-and-garden/Delaware-Native-Plants-for-Native-Bees.pdf#page=13
-- Shasta daisies WITH coriander attracted predators including lady beetles.
-- This does not isolate the effect of daisies alone:
-- https://s3.wp.wsu.edu/uploads/sites/2073/2014/09/Farmscaping-to-Enhance-Biological-Control.pdf#page=32
-- All three working equally within three tiles by dawn is a game rule.
