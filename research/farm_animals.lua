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
}
