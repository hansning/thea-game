-- research/farm_animals.lua: real-world facts about farm animals and pets,
-- gathered by Claude (Thea's researcher since 2026-12-06). Not loaded by the
-- game; Claude turns these into game data when there's a coop and pasture.
-- See docs/DATA_GUIDE.md.
--
-- priceCAD is nil everywhere for now: no good Ontario source yet. Hans may know
-- local prices (County feed stores, breeders); fill them in when we need them.
-- heightCm for birds is a rough estimate even on "checked" entries (sources give
-- weights, not heights).

local UMN = "University of Minnesota Extension, Raising chickens for eggs: https://extension.umn.edu/poultry/raising-chickens-eggs"
local MSU = "Mississippi State University Extension, Choosing the right breed for your backyard flock: https://extension.msstate.edu/publications/choosing-the-right-breed-for-your-backyard-flock"
local DUCKS = "Extension.org (poultry), Selecting a duck breed for small or backyard flocks: https://poultry.extension.org/articles/getting-started-with-small-and-backyard-poultry/selecting-a-duck-breed-for-small-or-backyard-poultry-flocks/"
local HWW_FOX = "Hinterland Who's Who, Red fox (poultry raids): https://www.hww.ca/wildlife/mammals/red-fox/"

-- What every hen shares (from UMN): starts laying at about 6 months; lays less in
-- short winter days (needs 12 to 14 hours of light) and while moulting in early
-- autumn; best in its first two years. Eats about 1.4 kg of feed a week, plus
-- crushed oyster shell and grit. Needs 0.3 to 0.5 square metres inside, roosts up
-- high, one nest box per 4 or 5 hens, and a closed coop at night.
local HEN_HOUSING = "Coop with roosts, one nest box per 4 or 5 hens, 0.3 to 0.5 square m each inside; closed at night, small holes sealed."
local HEN_FEED = "Layer feed (about 1.4 kg a week per hen), crushed oyster shell, grit; kitchen scraps, insects and greens."

return {
  ["base.chantecler"] = {
    status = "used",
    name = "Chantecler", breeds = { "White Chantecler" },
    heightCm = { 40, 50 }, weightKg = { 2.5, 2.5 }, -- estimated height; hen about 5.5 lb
    produce = { item = "egg", perWeek = { 3, 5 }, notes = "Up to 220 pale brown eggs a year. Lays well in winter." },
    feed = HEN_FEED, housing = HEN_HOUSING,
    temperament = "Calm when handled gently from a young age.",
    priceCAD = nil, predators = { "base.red_fox", "base.raccoon" },
    looks = "White feathers, a low red cushion comb and very small wattles. Developed in Oka, Quebec.",
    sources = { "The Livestock Conservancy, Chantecler Chicken: https://livestockconservancy.org/chantecler-chicken/", UMN, HWW_FOX },
  },

  ["base.hen_brown"] = {
    status = "checked",
    name = "Brown-egg hen", breeds = { "Rhode Island Red", "Wyandotte", "Barred Plymouth Rock", "Orpington" },
    heightCm = { 40, 50 }, weightKg = { 2.5, 3.9 },
    produce = { item = "egg", perWeek = { 4, 6 }, notes = "About 6 a week at best; fewer in winter and while moulting." },
    feed = HEN_FEED,
    housing = HEN_HOUSING,
    temperament = "Calm, docile and friendly. Rhode Island Reds and Wyandottes are cold-hardy and keep laying into cold weather.",
    priceCAD = nil,
    predators = { "base.red_fox", "base.raccoon", "base.barn_cat" },  -- also rats, owls and hawks
    looks = "Rusty red-brown feathers (or black-and-white barred), red comb and wattles, yellow legs.",
    sources = { UMN, MSU, HWW_FOX },
  },

  ["base.hen_white"] = {
    status = "checked",
    name = "White-egg hen", breeds = { "Leghorn" },
    heightCm = { 40, 50 }, weightKg = { 2.0, 2.5 },
    produce = { item = "egg", perWeek = { 5, 6 }, notes = "Laying breeds give 250 to 300 or more a year; fewer in winter." },
    feed = HEN_FEED,
    housing = HEN_HOUSING,
    temperament = "Nervous and flighty; light, quick and hard to catch.",
    priceCAD = nil,
    predators = { "base.red_fox", "base.raccoon", "base.barn_cat" },
    looks = "Slim all-white bird, large floppy red comb, white earlobes, yellow legs.",
    sources = { UMN, MSU, HWW_FOX },
  },

  ["base.hen_blue"] = {
    status = "checked",
    name = "Blue-egg hen", breeds = { "Ameraucana", "Araucana" },
    heightCm = { 40, 50 }, weightKg = { 2.0, 3.2 },
    produce = { item = "egg", perWeek = { 4, 5 }, notes = "About 250 blue or green eggs a year (Araucana)." },
    feed = HEN_FEED,
    housing = HEN_HOUSING,
    temperament = "Often flighty; good long-term layers that handle any climate.",
    priceCAD = nil,
    predators = { "base.red_fox", "base.raccoon", "base.barn_cat" },
    looks = "Fluffy cheek muffs and a beard, small pea comb, slate-blue legs; wheaten, blue or black feathers.",
    sources = { UMN, MSU, HWW_FOX },
  },

  ["base.duck"] = {
    -- Draft: weights for laying ducks and heightCm are estimates.
    status = "draft",
    name = "Laying duck", breeds = { "Khaki Campbell", "Indian Runner", "Welsh Harlequin" },
    heightCm = { 40, 65 },           -- Runners stand tall like bowling pins
    weightKg = { 1.6, 2.5 },
    produce = { item = "duck egg", perWeek = { 4, 6 }, notes = "Runners: about 4 a week for 8 months; good strains 300 a year. Campbells keep laying in winter with extra light." },
    feed = "Layer ration; forages worms and slugs in the garden.",
    housing = "Dry shed with deep bedding, closed at night; water deep enough to dip the head.",
    temperament = "Hardy but nervous and flighty; the flock stampedes when startled.",
    priceCAD = nil,
    predators = { "base.red_fox", "base.raccoon" },
    looks = "Khaki: soft brown-khaki body, green-bronze head on drakes. Runner: upright slim body, long neck.",
    sources = { DUCKS, HWW_FOX },
  },

  ["base.sheep"] = {
    -- Draft: heightCm and wool are typical figures, not yet sourced.
    status = "draft",
    name = "Sheep", breeds = { "Rideau Arcott (Canadian breed)", "Polled Dorset", "Suffolk", "Katahdin" },
    heightCm = { 60, 80 },
    weightKg = { 63, 105 },          -- mature ewes: Katahdin 63.5, Polypay 72.6, Suffolk 104.4
    produce = { item = "wool", perWeek = nil, notes = "Wool once a year (shearing); lambs in April or May. Rideau ewes average 2.3 lambs a birth; Dorsets 1.5." },
    feed = "Pasture in summer, hay in winter. Smaller ewes cost less to feed.",
    housing = "Barn or open shed for lambing and winter; fenced pasture.",
    temperament = "Gentle flock animals that panic when alone.",
    priceCAD = nil,
    predators = {},                  -- coyotes and dogs (not in the game yet)
    looks = "Rounded woolly white body; Suffolks have a black face and legs; Katahdins have hair, not wool.",
    sources = { "OMAFRA, Choosing breeds for producing profitable market lambs: https://www.ontario.ca/page/choosing-breeds-producing-profitable-market-lambs" },
  },

  ["base.goat"] = {
    -- Draft: heightCm and weightKg are typical breed figures, not yet sourced.
    status = "draft",
    name = "Dairy goat", breeds = { "Alpine", "Nubian", "LaMancha", "Nigerian Dwarf" },
    heightCm = { 50, 90 },           -- Nigerian Dwarf small, Alpine tall
    weightKg = { 30, 70 },
    produce = { item = "milk", perWeek = { 8, 30 }, notes = "Litres a week while milking (about 284 days a year): Alpine about 4.3 L a day, Nubian 3.2, Nigerian Dwarf 1.3. Peak 4 to 6 weeks after kidding." },
    feed = "Mostly hay and pasture; browses weeds and shrubs happily; grain for high-milk does; mineral supplement.",
    housing = "Dry, airy, bedded shed. Fence at least 120 cm, electrified woven wire or livestock panels: goats test every fence.",
    temperament = "Curious, clever escape artists.",
    priceCAD = nil,
    predators = {},
    looks = "Nubian: long floppy ears, Roman nose. Alpine: upright ears, two-tone coat. LaMancha: tiny ears.",
    sources = {
      "Penn State Extension, Dairy goat production: https://extension.psu.edu/dairy-goat-production",
      "Cornell (NYS 4-H), Dairy goat breeds: https://cals.cornell.edu/nys-4-h-animal-science-programs/livestock/goats/goat-fact-sheets/dairy-goat-breeds",
    },
  },

  ["base.dog_guardian"] = {
    status = "checked",
    name = "Livestock guardian dog", breeds = { "Great Pyrenees", "Anatolian Shepherd", "Komondor", "Kuvasz" },
    heightCm = { 64, 81 }, weightKg = { 37, 50 },   -- CKC: about 37 kg at 64 cm, 45 kg at 69 cm; taller dogs weigh more
    produce = nil,
    feed = "Dog food; a big dog eats a lot.",
    housing = "Lives with the flock, outdoors, all year.",
    temperament = "Calm, patient, self-assured; protective of its flock, independent, reserved with strangers. Guards without being told.",
    priceCAD = nil,
    predators = {},
    looks = "Huge fluffy white dog, sometimes grey or tan patches on ears and face; feathered tail.",
    sources = {
      "Great Pyrenees Club of Southern Ontario, Breed standard (CKC): https://www.great-pyrenees-club-of-southern-ontario.com/Great-Pyrenees-Breed-Standard.html",
      "American Kennel Club, Get to know the livestock guardian dog breeds: https://www.akc.org/expert-advice/dog-breeds/get-to-know-the-livestock-guardian-dog-breeds/",
    },
  },

  ["base.dog_herder"] = {
    -- Draft: weightKg is a typical figure; the breed standard gives height only.
    status = "draft",
    name = "Herding dog", breeds = { "Border Collie" },
    heightCm = { 48, 56 },           -- ideal 53 cm for males, females a little less
    weightKg = { 14, 20 },
    produce = nil,
    feed = "Dog food.",
    housing = "House or barn; needs daily work or long play.",
    temperament = "Keen, alert, responsive and intelligent; neither nervous nor aggressive.",
    priceCAD = nil,
    predators = {},
    looks = "Medium dog, mostly black with a white chest, collar and blaze (never mostly white); quick crouching run.",
    sources = { "Royal Kennel Club, Border Collie breed standard: https://www.royalkennelclub.com/breed-standards/pastoral/border-collie" },
  },

  ["base.dog_ratter"] = {
    -- Draft: weightKg is a typical figure; the breed standard gives height only.
    status = "draft",
    name = "Ratting terrier", breeds = { "Jack Russell Terrier" },
    heightCm = { 25, 30 },
    weightKg = { 5, 7 },
    produce = nil,
    feed = "Dog food.",
    housing = "House or barn.",
    temperament = "Bold, fearless, friendly and confident; a busy working terrier.",
    priceCAD = nil,
    predators = {},
    looks = "Small mostly-white dog with black and/or tan patches on the head and body.",
    sources = { "Royal Kennel Club, Jack Russell Terrier breed standard: https://www.royalkennelclub.com/breed-standards/terrier/jack-russell-terrier" },
  },

  ----------------------------------------------------------------------------
  -- Wave 2 candidates (docs/catalogue_plan.md), researched 2026-12-06.
  ----------------------------------------------------------------------------

  ["base.honeybee"] = {
    -- Draft: colony size and heightCm/weightKg are typical (one worker bee).
    status = "draft",
    name = "Honeybee hive", breeds = { "Italian", "Carniolan", "Buckfast" },
    heightCm = { 1.2, 1.5 }, weightKg = { 0.0001, 0.0001 },   -- one worker bee
    produce = { item = "honey", perWeek = nil, notes = "Ontario average 2025: about 30 kg per hive a year, taken in summer and early autumn. Also beeswax. Pollinates squash, cucumbers, fruit." },
    feed = "Flowers (nectar and pollen); sugar syrup in a poor year or before winter.",
    housing = "Wooden box hive on a stand, sheltered from wind, facing the morning sun.",
    temperament = "Calm if handled gently; a colony of tens of thousands. About 4 in 10 Ontario hives die over winter, mostly from varroa mites.",
    priceCAD = nil,
    predators = { "base.striped_skunk", "base.black_bear" },   -- skunks eat bees at the entrance; bears raid hives
    looks = "Stacked white or pale wooden boxes; small golden-brown striped bees at the entrance.",
    sources = {
      "OMAFRA, 2025 Provincial Apiarist Report: https://www.ontario.ca/document/annual-provincial-apiarist-reports/2025-provincial-apiarist-report",
      "OMAFRA, 2023 Provincial Apiarist Report (average 31.7 kg, 69.9 lb, per colony): https://ontario.ca/document/annual-provincial-apiarist-reports/2023-provincial-apiarist-report",
      "OMAFRA, Best management and biosecurity practices for beekeeping (a single-box colony should weigh at least 32 kg going into winter): https://www.ontario.ca/page/best-management-and-biosecurity-practices-beekeeping-ontario",
      "Penn State Extension, Skunks (raise hives 90 cm): https://extension.psu.edu/skunks-solutions-to-common-problems",
      "Hinterland Who's Who, Black bear: https://www.hww.ca/wildlife/mammals/black-bear/",
    },
  },

  ["base.heritage_turkey"] = {
    -- Draft: heights and temperament are typical figures.
    status = "draft",
    name = "Heritage turkey", breeds = { "Bourbon Red", "Narragansett" },
    heightCm = { 60, 100 }, weightKg = { 8, 15 },   -- standard hens 8 kg (18 lb), toms 15 kg (33 lb)
    produce = { item = "turkey egg", perWeek = { 2, 3 }, notes = "Mostly kept for meat; hens lay in spring." },
    feed = "Turkey or game-bird feed; forages bugs and grass on range.",
    housing = "Roost bars up high in a predator-proof shed; a fenced range.",
    temperament = "Curious and friendly; toms puff up and gobble in spring.",
    priceCAD = nil,
    predators = { "base.coyote", "base.red_fox", "base.raccoon" },
    looks = "Bourbon Red: deep mahogany-red body, white wing and tail feathers, red head and wattles.",
    sources = { "The Livestock Conservancy, Pick a breed: turkeys (2026): https://livestockconservancy.org/wp-content/uploads/2026/03/PickaBreedTurkeys2026.pdf" },
  },

  ["base.goose"] = {
    -- Draft: height and temperament are typical figures.
    status = "draft",
    name = "Goose", breeds = { "Toulouse" },
    heightCm = { 60, 90 }, weightKg = { 7, 11 },    -- exhibition Toulouse up to 11 kg
    produce = { item = "goose egg", perWeek = { 1, 2 }, notes = "About 50 eggs a year, in spring. A goose will sit on her eggs." },
    feed = "Mostly grass: geese graze; some grain.",
    housing = "Simple shed for nights; pasture and a pond or tub.",
    temperament = "Loud and watchful: honks at strangers, a farm alarm.",
    priceCAD = nil,
    predators = { "base.coyote", "base.red_fox" },
    looks = "Big grey goose: dark grey back, light grey breast, white belly, orange beak and feet.",
    sources = { "Oklahoma State University, Breeds of livestock: Toulouse geese: https://breeds.okstate.edu/poultry/geese/toulouse-geese" },
  },

  ["base.rabbit"] = {
    -- Draft: breeds, height and produce are typical figures.
    status = "draft",
    name = "Farm rabbit", breeds = { "New Zealand White", "Angora (wool)" },
    heightCm = { 20, 30 }, weightKg = { 4, 5 },     -- breeding does about 4.5 kg
    produce = { item = "rabbit manure", perWeek = nil, notes = "Angoras give soft wool. Rabbit droppings are a gentle garden fertilizer." },
    feed = "Hay, rabbit pellets, garden greens.",
    housing = "Hutch or colony pen out of sun and wind, wire floor guarded from diggers.",
    temperament = "Quiet and gentle when handled young.",
    priceCAD = nil,
    predators = { "base.red_fox", "base.coyote", "base.raccoon" },
    looks = "Plump white rabbit with pink eyes, or a fluffy cloud-like Angora.",
    sources = { "OMAFRA, Nutrient unit livestock information (rabbit weight): https://www.ontario.ca/page/2023-table-1-nutrient-unit-livestock-information" },
  },

  ["base.pig"] = {
    -- Draft: weights and breeds are typical figures.
    status = "draft",
    name = "Pig", breeds = { "Tamworth", "Berkshire" },
    heightCm = { 60, 90 }, weightKg = { 110, 250 },
    produce = nil,                   -- raised for meat; turns over soil by rooting
    feed = "Pig feed and vegetable scraps (never meat or anything that touched meat: disease risk).",
    housing = "Secure shelter and strong fence: pigs dig and climb, and escaped pigs quickly go wild.",
    temperament = "Clever, curious escape artists; dig with their snouts.",
    priceCAD = nil,
    predators = {},
    looks = "Tamworth: long ginger-red pig with upright ears. Berkshire: black with white feet and snout tip.",
    sources = { "Ontario Pork, Small-scale pig farming in Ontario: https://www.ontariopork.on.ca/producers/small" },
  },

  ["base.cow"] = {
    -- Draft: heights and milk are typical figures.
    status = "draft",
    name = "Cow", breeds = { "Jersey (dairy)", "Holstein (dairy)", "Hereford (beef)" },
    heightCm = { 120, 150 }, weightKg = { 450, 700 },  -- Jersey about 454 kg, big dairy cows 700, beef cows 590
    produce = { item = "milk", perWeek = nil, notes = "Dairy cows milk after calving; the County once had over 30 cheese factories." },
    feed = "Pasture in summer, hay in winter; water and salt.",
    housing = "Barn for winter and milking; fenced pasture.",
    temperament = "Calm herd animals that like routine.",
    priceCAD = nil,
    predators = {},
    looks = "Jersey: small fawn-brown cow with big dark eyes. Holstein: black-and-white patches.",
    sources = { "OMAFRA, Nutrient unit livestock information (cow weights): https://www.ontario.ca/page/2023-table-1-nutrient-unit-livestock-information", "Visit The County, Agricultural heritage (cheese factories): https://visitthecounty.com/blog/exploring-prince-edward-countys-agricultural-heritage" },
  },

  ["base.donkey"] = {
    -- Draft: heights and weights are typical figures.
    status = "draft",
    name = "Guard donkey", breeds = { "Standard donkey" },
    heightCm = { 90, 120 }, weightKg = { 180, 230 },
    produce = nil,                   -- guards sheep and goats from coyotes and dogs
    feed = "Grass hay with little grain; avoid lush pasture and cattle feed with ionophores (can kill a donkey).",
    housing = "Lives with the flock; a shed for shelter.",
    temperament = "Gentle with people but hates canines: stays with the flock, brays, chases and kicks at coyotes and dogs. Jennies and geldings guard best; jacks are too rough.",
    priceCAD = nil,
    predators = {},
    looks = "Grey-brown donkey with long ears, pale muzzle and belly, dark cross stripe over the shoulders.",
    sources = { "OMAFRA, Guidelines for using donkeys as guard animals with sheep: https://www.ontario.ca/page/guidelines-using-donkeys-guard-animals-sheep" },
  },
}
