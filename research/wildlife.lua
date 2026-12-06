-- research/wildlife.lua: real-world facts about wild animals on and around
-- the farm, gathered by Claude (Thea's researcher since 2026-12-06).
-- Not loaded by the game; Claude turns these into data/animals.lua.
-- See docs/DATA_GUIDE.md.
--
-- Deterrents listed here are humane only (rule 4 in the guide). Some sources also
-- describe trapping or killing; that's left out on purpose.
-- habituates = true where a source says the animal learns to ignore a scare;
-- nil where no source says either way.

local RABBITS = "University of Maryland Extension, Eastern cottontail rabbits in gardens: https://www.extension.umd.edu/resource/eastern-cottontail-rabbits-gardens-and-home-landscapes-fs-2024-0703"

return {
  ["base.raccoon"] = {
    status = "checked",
    name = "Raccoon", latin = "Procyon lotor",
    lengthCm = { 65, 95 },           -- nose to tail tip; adults average 80 cm, males 25% bigger
    weightKg = { 4, 10 },            -- northern adults 6 to 8 kg; fat ones up to 28 kg in autumn
    active = { "night" },            -- any of "dawn", "day", "dusk", "night"
    seasons = "All year. Dens through cold spells in winter, living on fat (not true hibernation); by late autumn up to half its weight is fat.",
    diet = "Omnivore: corn, crayfish, fruit and nuts first; insects, frogs and small animals in spring; berries and garden crops in summer; corn and acorns in autumn.",
    eatsCrops = { "base.corn" },     -- 'relishes' sweet corn; also melons and orchard fruit
    behaviour = "Clever, uses its hands, learns routines. Raids corn about one day before it's ripe. Mothers teach the young to climb, hunt and swim; communal dens of 4 or 5 are common.",
    deterredBy = { "two-wire electric fence (about 15 and 35 cm off the ground)", "secure poultry housing at night", "removing food: fallen fruit, garbage, pet food" },
    habituates = true,               -- 'raccoons soon learn the range of chained dogs'
    trustFoods = { "fruit", "corn" },  -- what a gentle player could offer (game only)
    habitat = "Hardwood swamps, floodplain forest, marshes and farmland near water. Rural home range about 1 to 4 square km.",
    looks = "Grey fur, black mask over the eyes, 5 to 10 black-and-brown rings on a bushy tail, hand-like front paws.",
    sources = {
      "Hinterland Who's Who (Canadian Wildlife Federation), Raccoon: https://www.hww.ca/wildlife/mammals/raccoon/",
      "UMass Extension, Managing wildlife damage in maturing sweet corn: https://www.umass.edu/agriculture-food-environment/vegetable/fact-sheets/managing-wildlife-damage-in-maturing-sweet-corn",
    },
  },

  ["base.cottontail"] = {
    status = "checked",
    name = "Eastern cottontail", latin = "Sylvilagus floridanus",
    lengthCm = { 38, 46 },
    weightKg = { 1.0, 1.4 },
    active = { "dawn", "dusk", "night" },  -- crepuscular; more daytime activity in cold weather
    seasons = "All year. Eats bark, buds and twigs in winter (sumac, raspberry canes, dogwood, young birch).",
    diet = "Herbivore: clover, dandelion, grasses and young leaves in summer; bark and twigs in winter.",
    eatsCrops = { "base.carrot", "base.green_bean", "base.bok_choy", "base.gai_lan", "base.cauliflower", "base.cilantro" },
    behaviour = "Shy and solitary. Rests in the same shallow 'form' each day; freezes, then zig-zags to cover. Stamps its hind feet. Breeds March to September, 3 to 5 litters a year. Numbers boom and crash every 7 to 10 years.",
    deterredBy = { "chicken-wire fence 90 to 120 cm tall, 2.5 cm mesh, bottom buried 15 cm and bent outward", "wire guards around young trees", "clearing brush piles near the garden", "planting away from the forest edge", "foxes and hawks nearby" },
    habituates = nil,
    trustFoods = { "clover", "carrot tops" },
    habitat = "Edges: hedgerows and thickets beside old fields and meadows. Home range about 3 hectares. Arrived in southern Ontario only around 1860, following land clearing.",
    looks = "Grey-brown fur, big upright ears, large dark eyes, fluffy white 'cotton' tail.",
    sources = {
      "Ottawa Field-Naturalists' Club, Eastern cottontails at the Fletcher Wildlife Garden: https://ofnc.ca/programs/fletcher-wildlife-garden/flora-and-fauna-at-the-fwg/eastern-cottontails-at-the-fwg",
      RABBITS,
    },
  },

  ["base.red_fox"] = {
    status = "checked",
    name = "Red fox", latin = "Vulpes vulpes",
    lengthCm = { 90, 112 },          -- about a third of it is tail
    weightKg = { 3.6, 6.8 },
    active = { "dusk", "night", "dawn" },
    seasons = "All year. Pups born March to May in a den (often an old groundhog burrow in dry sandy soil, facing south); shelters in thickets in autumn and winter.",
    diet = "Mostly voles, mice and squirrels; also fruit and berries, insects, birds, eggs. Takes poultry when it's safe and easy.",
    eatsCrops = {},                  -- eats wild fruit, not our crops; it hunts crop-eating rodents
    behaviour = "Shy, secretive and nervous. Hunts with keen ears and nose. Both parents feed the pups; young males may roam up to 250 km in their first autumn.",
    deterredBy = { "closing poultry in a secure coop at night", "livestock guardian dog" },
    habituates = nil,
    trustFoods = { "berries" },
    habitat = "Farmland, field edges and thickets. Home range 4 to 8 square km.",
    looks = "Rusty orange-red coat, white chest and tail tip, black legs and ear backs, big bushy tail.",
    sources = {
      "Hinterland Who's Who (Canadian Wildlife Federation), Red fox: https://www.hww.ca/wildlife/mammals/red-fox/",
      "University of Minnesota Extension, Raising chickens for eggs (predators): https://extension.umn.edu/poultry/raising-chickens-eggs",
    },
  },

  ["base.striped_skunk"] = {
    -- Draft: sources give "up to 80 cm" and "about 3.25 kg on average"; the
    -- lower ends of both ranges are estimates.
    status = "draft",
    name = "Striped skunk", latin = "Mephitis mephitis",
    lengthCm = { 55, 80 },           -- up to 80 cm with the tail
    weightKg = { 2, 4.5 },           -- average about 3.25 kg
    active = { "night" },
    seasons = "All year, but dormant for about a month in the coldest part of winter; may share a den for warmth.",
    diet = "Omnivore: grasshoppers, crickets, white grubs and beetles in spring and summer; mice in winter; berries in autumn; eggs.",
    eatsCrops = { "base.corn" },     -- occasionally: bites the lower ears, stalk left standing
    behaviour = "Slow, mild-tempered and deliberate. Sprays only when cornered (reaches about 6 m), never inside its den. Digs small cone-shaped holes (8 to 10 cm) hunting lawn grubs.",
    deterredBy = { "fencing buried 45 to 60 cm deep", "tight lids on garbage", "no pet food outside", "beehives raised about 90 cm" },
    habituates = nil,                -- lights and radios 'do not have a high success rate'
    trustFoods = { "insects", "berries" },
    habitat = "Open mixed woods and grassland; dens in old fox or groundhog burrows, under porches and in cellars.",
    looks = "Glossy black fur, white stripe from head splitting into two down the back, white-edged bushy tail.",
    sources = {
      "Nature Conservancy of Canada, Striped skunk: https://natureconservancy.ca/en/what-we-do/resource-centre/featured-species/mammals/striped-skunk.html",
      "Penn State Extension, Skunks: solutions to common problems: https://extension.psu.edu/skunks-solutions-to-common-problems",
    },
  },

  ["base.wild_turkey"] = {
    -- Draft: lengthCm is a typical field-guide figure, not yet sourced.
    status = "draft",
    name = "Wild turkey (eastern)", latin = "Meleagris gallopavo silvestris",
    lengthCm = { 76, 117 },
    weightKg = { 3.6, 11 },          -- hens 3.6 to 5.4 kg; toms 5 to 11 kg
    active = { "day" },              -- roosts high in big trees at night, same tree each night
    seasons = "All year. In deep snow may stay on the roost for days. Hens and young flock together from midsummer to autumn.",
    diet = "Omnivore: green plants in spring; insects in summer (the young need them); nuts, fruit, waste grain, frogs in autumn; nuts, seeds and corn in winter.",
    eatsCrops = { "base.corn" },     -- seed, seedlings and ripe ears; often blamed for other animals' damage
    behaviour = "Lives in flocks, walks more than it flies. Toms can be bold in spring mating season. Wiped out in Ontario by 1909; brought back from 1984, now common.",
    deterredBy = { "low fence (60 cm) for small areas: turkeys walk around", "scarecrows, sprinklers, mylar balloons", "a dog that chases but doesn't catch", "not feeding them" },
    habituates = nil,
    trustFoods = { "corn", "seeds" },
    habitat = "Mixed woods next to fields; winter range about 40 to 80 hectares.",
    looks = "Big dark bronze bird, bare blue-and-red head, fanned tail with chestnut tips, toms have a 'beard' on the chest.",
    sources = {
      "Ontario Ministry of Natural Resources, Wild turkey in Ontario: https://ontario.ca/page/wild-turkey-ontario",
      "Cornell Cooperative Extension, Wild turkey fact sheet (via Maine DACF): https://www.maine.gov/DACF/php/gotpests/othercritters/factsheets/turkey-cornell.pdf",
    },
  },

  ["base.barn_cat"] = {
    -- Draft: size and weight are typical domestic-cat figures, not yet sourced.
    status = "draft",
    name = "Barn cat", latin = "Felis catus",
    lengthCm = { 70, 90 },
    weightKg = { 3, 5.5 },
    active = { "dawn", "dusk", "night" },
    seasons = "All year; needs a barn and an insulated shelter for winter.",
    diet = "Fed daily by the farmer; hunts mice, rats and moles around barns.",
    eatsCrops = {},
    behaviour = "Working cats are often feral or semi-feral: independent, many dislike being touched, not lap cats. A semi-feral cat can become friendly.",
    deterredBy = {},
    habituates = nil,
    trustFoods = { "cat food", "fish" },
    habitat = "Barns, sheds and workshops. Kept in a closed room for 3 to 4 weeks when new so it learns this is home.",
    looks = "Short-haired tabby or patched cat, lean, one ear tipped (a sign it's been spayed or neutered).",
    sources = {
      "Ontario SPCA, Working Cat Program: https://ontariospca.ca/working-cat-program/",
      "University of Minnesota Extension, Raising chickens for eggs (cats as poultry predators): https://extension.umn.edu/poultry/raising-chickens-eggs",
    },
  },
}
