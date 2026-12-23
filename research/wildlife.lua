-- research/wildlife.lua: real-world facts about wild animals on and around
-- the farm, gathered by Claude (Thea's researcher since 2026-12-06).
-- Not loaded by the game; Claude turns these into data/animals.lua.
-- See docs/DATA_GUIDE.md.
--
-- Deterrents listed here are humane only (rule 4 in the guide). Some sources also
-- describe trapping or killing; that's left out on purpose.
-- habituates = true where a source says the animal learns to ignore a scare;
-- nil where no source says either way.

local HERPS = "City of Toronto, Reptiles and Amphibians of Toronto (Biodiversity Series): https://www.toronto.ca/wp-content/uploads/2020/05/965b-City-Planning-Reptiles-and-Amphibians-of-Toronto-Biodiversity-Series.pdf"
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

  ----------------------------------------------------------------------------
  -- Wave 2 candidates (docs/catalogue_plan.md), researched 2026-12-06.
  -- Not in the game yet: Hans picks which ones go in.
  -- "draft" entries say in a comment which numbers still need a source.
  ----------------------------------------------------------------------------

  ["base.groundhog"] = {
    status = "draft",                -- active times are typical (day), not on the page
    name = "Groundhog (woodchuck)", latin = "Marmota monax",
    lengthCm = { 40, 65 },           -- including a 15 cm tail
    weightKg = { 2, 4 },
    active = { "day" },
    seasons = "Hibernates from late September or October until March or later.",
    diet = "Green plants: clover, alfalfa, wild plants and garden crops.",
    eatsCrops = { "base.lettuce", "base.green_bean", "base.snow_pea", "base.carrot", "base.cabbage", "base.squash" },  -- 'garden crops' on HWW; the list is typical, not sourced crop by crop
    behaviour = "Spends its days eating and sunning near its burrow, which has a main door, lookout holes, a toilet room and a nest room.",
    deterredBy = { "a fence buried below ground (it digs)", "keeping grass short around the garden" },
    habituates = nil,
    trustFoods = { "clover", "lettuce" },
    habitat = "Fields, clearings, thin woods and rocky hillsides; avoids wet ground.",
    looks = "Chunky brown-grey rodent, short legs, small round ears, bushy short tail; sits up on its haunches.",
    sources = { "Hinterland Who's Who, Woodchuck: https://hww.ca/en/wildlife/mammals/woodchuck.html", RABBITS },
  },

  ["base.white_tailed_deer"] = {
    status = "draft",                -- length and active times are typical figures
    name = "White-tailed deer", latin = "Odocoileus virginianus",
    lengthCm = { 150, 210 },
    weightKg = { 50, 135 },          -- big bucks around 110 kg; up to 200 kg in the north
    active = { "dawn", "dusk" },
    seasons = "Gathers in sheltered 'deer yards' in deep snow. Fawns born late May or early June; the rut peaks in the last two weeks of November.",
    diet = "Leafy plants, mushrooms and berries in summer; twigs, buds and acorns in autumn and winter.",
    eatsCrops = { "base.lettuce", "base.green_bean", "base.apple", "base.corn" },  -- typical, not sourced crop by crop
    behaviour = "Mothers leave fawns hidden alone for hours. Bucks grow antlers each year and spar in the rut. Flashes its white tail when it runs.",
    deterredBy = { "tall fence (deer jump high)", "guardian dog" },
    habituates = true,               -- not yet sourced
    trustFoods = { "apples", "acorns" },
    habitat = "Woods and brushy edges next to fields.",
    looks = "Tan-brown in summer, grey-brown in winter; white throat, belly and the underside of its tail; bucks have antlers; fawns are spotted.",
    sources = { "Hinterland Who's Who, White-tailed deer: https://hww.ca/en/wildlife/mammals/white-tailed-deer.html" },
  },

  ["base.coyote"] = {
    status = "checked",
    name = "Eastern coyote", latin = "Canis latrans",
    lengthCm = { 120, 150 },         -- males, including a 30 to 40 cm tail; females about four-fifths
    weightKg = { 9, 23 },
    active = { "dusk", "night", "dawn" },  -- calls mainly from sunset to sunrise
    seasons = "All year. 3 to 7 pups born in spring in a burrow.",
    diet = "Rabbits, mice and voles, wild fruit, insects, carrion; sometimes fawns or sheep.",
    eatsCrops = {},
    behaviour = "Howls and yips at night. Spread into Ontario around 1900 as the land was cleared.",
    deterredBy = { "livestock guardian dog", "sheep and poultry closed in at night" },
    habituates = nil,
    trustFoods = {},
    habitat = "Almost anywhere: farmland, woods, marsh edges.",
    looks = "Like a lean grey-brown dog with a narrow muzzle, big ears and a bushy black-tipped tail held low.",
    sources = { "Hinterland Who's Who, Coyote: https://www.hww.ca/wildlife/mammals/coyote/" },
  },

  ["base.grey_squirrel"] = {
    status = "draft",                -- adult size is a typical figure
    name = "Eastern grey squirrel", latin = "Sciurus carolinensis",
    lengthCm = { 38, 52 },
    weightKg = { 0.4, 0.7 },
    active = { "day" },              -- early morning and mid-afternoon in summer, midday in winter
    seasons = "All year; doesn't hibernate.",
    diet = "Maple buds, berries, apples, nuts in autumn, insects, bird-feeder seed: 400 to 900 g a week.",
    eatsCrops = { "base.apple" },    -- digs up bulbs; 'doesn't significantly damage crops'
    behaviour = "Buries hundreds of nuts each autumn and finds them by smell. Runs up to 25 km/h. In Ontario most are black, not grey.",
    deterredBy = {},
    habituates = nil,
    trustFoods = { "nuts" },
    habitat = "Hardwood woods, especially oak and hickory; towns.",
    looks = "Black or grey squirrel with a big fluffy tail; leafy nest high in a tree.",
    sources = { "Hinterland Who's Who, Eastern grey squirrel: https://www.hww.ca/wildlife/mammals/eastern-grey-squirrel/" },
  },

  ["base.red_squirrel"] = {
    status = "draft",                -- size and active times are typical figures
    name = "Red squirrel", latin = "Tamiasciurus hudsonicus",
    lengthCm = { 27, 35 },
    weightKg = { 0.15, 0.25 },
    active = { "day" },
    seasons = "All year.",
    diet = "Stored conifer seeds, plus mushrooms, berries, insects and bird eggs.",
    eatsCrops = {},
    behaviour = "Small, feisty and territorial; scolds intruders with loud chattering.",
    deterredBy = {},
    habituates = nil,
    trustFoods = { "pine cones" },
    habitat = "Conifer woods (pine, cedar, hemlock).",
    looks = "Small rusty-red squirrel, white belly, white eye ring, ear tufts in winter.",
    sources = { "Parks Canada, Rouge National Urban Park mammals: https://parks.canada.ca/pn-np/on/rouge/nature/faune-wildlife/mammifieres-mammals" },
  },

  ["base.chipmunk"] = {
    status = "checked",
    name = "Eastern chipmunk", latin = "Tamias striatus",
    lengthCm = { 20, 30 },
    weightKg = { 0.08, 0.125 },
    active = { "day" },
    seasons = "Underground from about November to early March, waking every 1 to 8 days to eat from its store.",
    diet = "Seeds mostly; insects, berries, mushrooms, sometimes eggs.",
    eatsCrops = {},
    behaviour = "Stuffs its cheek pouches with seeds and stores them in its burrow (45 to 85 cm deep, with hidden doors).",
    deterredBy = {},
    habituates = nil,
    trustFoods = { "seeds" },
    habitat = "Forest edges and young woods; stone walls and woodpiles.",
    looks = "Tiny reddish-brown squirrel with black-and-white stripes down its back and face; tail held straight up.",
    sources = { "Hinterland Who's Who, Chipmunk: https://www.hww.ca/wildlife/mammals/chipmunk/" },
  },

  ["base.meadow_vole"] = {
    status = "draft",                -- size and active times are typical figures
    name = "Meadow vole", latin = "Microtus pennsylvanicus",
    lengthCm = { 13, 19 },
    weightKg = { 0.02, 0.06 },
    active = { "day", "night" },
    seasons = "All year; runs in tunnels under the snow in winter.",
    diet = "Grasses, seeds and roots.",
    eatsCrops = { "base.carrot", "base.apple" },  -- gnaws roots and young tree bark; not yet sourced
    behaviour = "Makes runways through grass; its tunnels mix and aerate soil. Food for foxes, coyotes, owls and hawks: the red fox's favourite.",
    deterredBy = { "barn cat", "kestrels and owls", "short grass around young trees" },
    habituates = nil,
    trustFoods = {},
    habitat = "Grassy fields and meadows.",
    looks = "Small round brown 'field mouse' with a short tail, tiny ears and small eyes.",
    sources = { "Parks Canada, Rouge National Urban Park mammals: https://parks.canada.ca/pn-np/on/rouge/nature/faune-wildlife/mammifieres-mammals", "Hinterland Who's Who, Red fox: https://www.hww.ca/wildlife/mammals/red-fox/" },
  },

  ["base.deer_mouse"] = {
    status = "draft",                -- no source fetched yet; typical figures
    name = "Deer mouse", latin = "Peromyscus maniculatus",
    lengthCm = { 12, 20 },
    weightKg = { 0.015, 0.03 },
    active = { "night" },
    seasons = "All year; moves into barns and sheds in autumn.",
    diet = "Seeds, nuts, insects, berries.",
    eatsCrops = { "base.corn" },
    behaviour = "Big-eyed climber that stores seeds in sheds and drawers. Barn cats and terriers hunt it.",
    deterredBy = { "barn cat", "ratting terrier", "seed kept in tins" },
    habituates = nil,
    trustFoods = {},
    habitat = "Woods, fields, barns.",
    looks = "Small mouse, brown on top and pure white below, big dark eyes and ears, two-toned tail.",
    sources = { "Ontario SPCA, Working Cat Program (rodent control): https://ontariospca.ca/working-cat-program/" },
  },

  ["base.opossum"] = {
    status = "draft",                -- size and weight are typical figures
    name = "Virginia opossum", latin = "Didelphis virginiana",
    lengthCm = { 60, 85 },           -- about house-cat size
    weightKg = { 2, 5 },
    active = { "dusk", "night" },    -- sometimes forages by day in winter
    seasons = "All year; a southern animal that recently reached southern and eastern Ontario.",
    diet = "Almost anything: insects, worms, small animals, berries, garbage, compost, bird seed.",
    eatsCrops = { "base.tomato", "base.strawberry" },  -- not yet sourced
    behaviour = "Canada's only marsupial. 'Plays dead' for up to six hours when scared. Babies are dime-sized at birth and ride in the pouch for about two months.",
    deterredBy = { "compost and garbage kept closed" },
    habituates = nil,
    trustFoods = { "fruit" },
    habitat = "Parks, ravines and farm edges.",
    looks = "Grey shaggy fur, pointed white face, pink nose, black ears, long bare pink tail.",
    sources = { "The Canadian Encyclopedia, Opossum: https://thecanadianencyclopedia.ca/en/article/opossum", "City of Toronto, Biodiversity series: Mammals: https://www.toronto.ca/wp-content/uploads/2017/08/9718-Biodiversity-MammalsBook-Division-Planning-And-Development-part1.pdf" },
  },

  ["base.big_brown_bat"] = {
    status = "checked",
    name = "Big brown bat", latin = "Eptesicus fuscus",
    lengthCm = { 8, 8 },             -- head and body; wingspan about 30 cm
    weightKg = { 0.014, 0.02 },
    active = { "dusk", "night" },
    seasons = "Hibernates in winter, travelling up to tens of km to a cave, mine or building.",
    diet = "Flying insects, especially beetles; bats eat half to all of their weight in insects a night in summer.",
    eatsCrops = {},
    behaviour = "Catches insects in the skin between its back legs. Nursery colonies live in barns, attics and hollow trees.",
    deterredBy = {},
    habituates = nil,
    trustFoods = {},
    habitat = "Barns and buildings in summer; caves and mines in winter.",
    looks = "Glossy brown fur, black leathery wings and ears, small dark face.",
    sources = { "City of Toronto, Biodiversity series: Mammals: https://www.toronto.ca/wp-content/uploads/2017/08/9718-Biodiversity-MammalsBook-Division-Planning-And-Development-part1.pdf", "Hinterland Who's Who, Bats: https://www.hww.ca/wildlife/mammals/bats/" },
  },

  ["base.porcupine"] = {
    status = "checked",
    name = "Porcupine", latin = "Erethizon dorsatum",
    lengthCm = { 68, 100 },
    weightKg = { 4.5, 5.5 },         -- average females and males
    active = { "night" },            -- feeds at any hour in dry winter weather
    seasons = "All year; doesn't hibernate, stays within 100 m of its den in winter.",
    diet = "Inner bark in winter; maple bark, catkins and leaves in spring. Gnaws wood and leather for the salt.",
    eatsCrops = { "base.apple" },    -- tree bark; not yet sourced
    behaviour = "Slow and mostly alone. More than 30,000 quills; lashes its tail when threatened (it can't throw them).",
    deterredBy = { "wire guards around young trees" },
    habituates = nil,
    trustFoods = { "salt" },
    habitat = "Woods; dens in rocky ledges and rock piles.",
    looks = "Round dark-brown body covered in long yellow-tipped quills; small face and dark eyes.",
    sources = { "Hinterland Who's Who, Porcupine: https://www.hww.ca/wildlife/mammals/porcupine/" },
  },

  ["base.beaver"] = {
    status = "checked",
    name = "Beaver", latin = "Castor canadensis",
    lengthCm = { 100, 130 },         -- tail included
    weightKg = { 16, 32 },
    active = { "dusk", "night" },    -- not on the page; typical
    seasons = "All year; lives on a food pile of branches stored under the ice.",
    diet = "Bark and twigs of aspen, poplar, willow and birch: about 216 trees a year.",
    eatsCrops = {},
    behaviour = "Builds dams (up to 5.5 m high) that make ponds, and a lodge about 5 m wide with underwater doors. Mates for life; slaps its tail to warn.",
    deterredBy = { "wire around trees it shouldn't cut" },
    habituates = nil,
    trustFoods = { "poplar twigs" },
    habitat = "Ponds, creeks and marshes with trees nearby.",
    looks = "Big brown rodent with orange front teeth and a flat scaly paddle tail.",
    sources = { "Hinterland Who's Who, Beaver: https://www.hww.ca/wildlife/mammals/beaver/" },
  },

  ["base.muskrat"] = {
    status = "checked",
    name = "Muskrat", latin = "Ondatra zibethicus",
    lengthCm = { 50, 75 },           -- body about 50 cm, tail up to 25 cm
    weightKg = { 0.8, 1.2 },         -- about 1 kg
    active = { "dusk", "night" },    -- usually seen swimming in late evening
    seasons = "All year.",
    diet = "Cattails first; bulrushes, horsetails, pondweeds, sedges; fish, frogs and clams when plants run short.",
    eatsCrops = {},
    behaviour = "Builds dome lodges of cattails (0.5 to 1.5 m high). Can stay underwater 15 minutes.",
    deterredBy = {},
    habituates = nil,
    trustFoods = { "cattail roots" },
    habitat = "Marshes and slow streams 1 to 2 m deep.",
    looks = "Dark brown glossy fur, small ears, long flat scaly tail it sculls side to side.",
    sources = { "Hinterland Who's Who, Muskrat: https://hww.ca/en/wildlife/mammals/muskrat.html" },
  },

  ["base.mink"] = {
    status = "draft",                -- active times are typical
    name = "Mink", latin = "Neovison vison",
    lengthCm = { 45, 60 },           -- males 50 to 60 cm; females about a quarter smaller
    weightKg = { 0.6, 1.0 },
    active = { "dusk", "night" },
    seasons = "All year.",
    diet = "Fish, frogs, salamanders, crayfish, birds, snakes, small mammals up to muskrat size.",
    eatsCrops = {},
    behaviour = "Dives 5 to 6 m and swims 30 m underwater. Sprays a strong musk when threatened. Will raid a poorly closed hen house.",
    deterredBy = { "poultry closed in a tight coop at night" },
    habituates = nil,
    trustFoods = { "fish" },
    habitat = "Shores of creeks, marshes and the bay.",
    looks = "Slim dark chocolate-brown weasel with a white chin patch and a bushy tail.",
    sources = { "City of Toronto, Biodiversity series: Mammals: https://www.toronto.ca/wp-content/uploads/2017/08/9718-Biodiversity-MammalsBook-Division-Planning-And-Development-part1.pdf", "Penn State Extension, Skunks (poultry predators compared): https://extension.psu.edu/skunks-solutions-to-common-problems" },
  },

  ["base.river_otter"] = {
    status = "checked",
    name = "River otter", latin = "Lontra canadensis",
    lengthCm = { 100, 130 },
    weightKg = { 6, 9 },             -- adult males about 7.75 kg
    active = { "day", "dusk", "night" },  -- active all winter
    seasons = "All year, even under the ice.",
    diet = "Fish, frogs, tadpoles, newts, insects, voles and muskrats.",
    eatsCrops = {},
    behaviour = "Playful and sociable with strong family ties; slides down snowy banks.",
    deterredBy = {},
    habituates = nil,
    trustFoods = { "fish" },
    habitat = "Clear lakes, rivers, marshes and bays; dens in hollow logs or old beaver lodges.",
    looks = "Long sleek brown body, pale throat, thick tapering tail, webbed feet, whiskered face.",
    sources = { "University of Ottawa, Canadian Mammals fact base (river otter): https://www.site.uottawa.ca/~tcl/factguru1/animals/adultmaleriverotter_table.html" },
  },

  ["base.ermine"] = {
    status = "draft",                -- size and active times are typical
    name = "Ermine (short-tailed weasel)", latin = "Mustela richardsonii",
    lengthCm = { 20, 34 },
    weightKg = { 0.05, 0.12 },
    active = { "day", "night" },
    seasons = "All year; turns white in winter except the black tail tip.",
    diet = "Mostly mice and voles.",
    eatsCrops = {},
    behaviour = "Tiny, fast and fearless; bounds along in loops; a big help against mice.",
    deterredBy = { "poultry closed in a tight coop at night" },
    habituates = nil,
    trustFoods = {},
    habitat = "Meadow edges, shrubby stream banks, lakeshores, stone walls.",
    looks = "Slim brown weasel with a white belly and black tail tip; all white but the tail tip in winter.",
    sources = { "University of Ottawa, Canadian Mammals fact base (ermine): https://site.uottawa.ca/~tcl/factguru1/animals/ermine.html" },
  },

  ["base.fisher"] = {
    status = "draft",                -- no size source fetched yet; typical figures
    name = "Fisher", latin = "Pekania pennanti",
    lengthCm = { 75, 120 },
    weightKg = { 2, 6 },
    active = { "dusk", "night" },
    seasons = "All year. Was gone from southern Ontario by the early 1900s and is returning.",
    diet = "Squirrels, hares, mice, birds, berries; one of the few hunters of porcupines.",
    eatsCrops = {},
    behaviour = "A big, shy forest weasel that climbs well. Despite the name, it doesn't fish.",
    deterredBy = { "poultry closed in a tight coop at night" },
    habituates = nil,
    trustFoods = {},
    habitat = "Mature mixed and conifer woods.",
    looks = "Dark brown, cat-sized weasel with a long bushy tail and grizzled face.",
    sources = { "City of Toronto, Biodiversity series: Mammals: https://www.toronto.ca/wp-content/uploads/2017/08/9718-Biodiversity-MammalsBook-Division-Planning-And-Development-part1.pdf" },
  },

  ["base.star_nosed_mole"] = {
    status = "draft",                -- no source fetched yet; typical figures
    name = "Star-nosed mole", latin = "Condylura cristata",
    lengthCm = { 15, 21 },
    weightKg = { 0.035, 0.075 },
    active = { "day", "night" },
    seasons = "All year; swims under the ice in winter.",
    diet = "Worms, insect larvae, small water animals.",
    eatsCrops = {},
    behaviour = "Its nose has 22 pink fleshy 'fingers' it uses to feel for food faster than the eye can follow. Pushes up small mounds in wet ground.",
    deterredBy = {},
    habituates = nil,
    trustFoods = { "worms" },
    habitat = "Wet meadows, marsh edges and stream banks.",
    looks = "Small black velvet mole with big digging hands and a pink star of tentacles on its nose.",
    sources = { "TODO: find an Ontario or Canadian source" },
  },

  ["base.black_bear"] = {
    status = "checked",
    name = "Black bear", latin = "Ursus americanus",
    lengthCm = { 130, 170 },         -- about 150 cm
    weightKg = { 70, 135 },          -- average females and males
    active = { "dawn", "day", "dusk" },  -- mostly at night near people
    seasons = "Dens from about early November to spring. Very rare in the County (a rare visitor at most).",
    diet = "Mostly plants, berries and nuts; ants, fish, carrion; sometimes beehives and livestock.",
    eatsCrops = { "base.apple", "base.raspberry" },  -- berries and fruit; not sourced crop by crop
    behaviour = "Shy and secretive; climbs and swims well; runs up to 55 km/h.",
    deterredBy = { "electric fence around beehives", "no food left outside" },
    habituates = true,               -- not yet sourced
    trustFoods = {},
    habitat = "Big woods and dense bush.",
    looks = "Big black bear with a brown muzzle, round ears and no shoulder hump.",
    sources = { "Hinterland Who's Who, Black bear: https://www.hww.ca/wildlife/mammals/black-bear/" },
  },

  ["base.bobcat"] = {
    status = "draft",                -- length and active times are typical
    name = "Bobcat", latin = "Lynx rufus",
    lengthCm = { 65, 105 },
    weightKg = { 5, 18 },
    active = { "dusk", "night" },
    seasons = "All year. Very rare this far south-east in Ontario.",
    diet = "Mainly hares; other small mammals and birds; sometimes deer.",
    eatsCrops = {},
    behaviour = "Secretive; seen far more often on trail cameras than in person.",
    deterredBy = { "poultry closed in at night" },
    habituates = nil,
    trustFoods = {},
    habitat = "Woods and brushy country; spread north after land clearing.",
    looks = "Spotted tawny cat twice a house cat's size, short bobbed tail with a black tip, tufted ears.",
    sources = { "The Canadian Encyclopedia, Bobcat: https://thecanadianencyclopedia.ca/en/article/bobcat" },
  },

  -- Reptiles and amphibians (wave 2 candidates) ------------------------------
  -- Most facts from one source: City of Toronto, Reptiles and Amphibians of
  -- Toronto (Biodiversity Series). Lengths it didn't give are typical figures.

  ["base.painted_turtle"] = {
    status = "draft",                -- weight is a typical figure
    name = "Midland painted turtle", latin = "Chrysemys picta marginata",
    lengthCm = { 11, 14 },           -- females' shell
    weightKg = { 0.3, 0.5 },         -- typical, not on the page
    active = { "day" },
    seasons = "Spends about 7 months of the year under water and ice. Mates March to mid-June; nests May to mid-July (3 to 14 eggs).",
    diet = "Insects, algae, duckweed, small fish, frogs, crayfish.",
    eatsCrops = {},
    behaviour = "Basks in rows on logs. The only native Ontario turtle not at risk.",
    deterredBy = {},
    habituates = nil,
    trustFoods = {},
    habitat = "Ponds, marshes, lakes and slow creeks with soft bottoms and water plants.",
    looks = "Smooth dark olive shell edged in red; yellow stripes on the head and neck.",
    sources = { HERPS },
  },

  ["base.snapping_turtle"] = {
    status = "draft",                -- shell length and active times are typical
    name = "Snapping turtle", latin = "Chelydra serpentina",
    lengthCm = { 20, 47 },
    weightKg = { 4.5, 32 },          -- big ones over 32 kg
    active = { "day", "night" },
    seasons = "Winters under water. Females lay 20 to 40 eggs, often in sandy roadsides or gardens in June.",
    diet = "Almost anything in the water: fish, frogs, plants, carrion.",
    eatsCrops = {},
    behaviour = "Canada's biggest freshwater turtle; can live over 100 years. Shy in water, snaps when cornered on land. Special Concern in Ontario.",
    deterredBy = {},
    habituates = nil,
    trustFoods = {},
    habitat = "Rivers, streams, ponds and marshes.",
    looks = "Big rough dark shell with saw-tooth back edge, huge head with a hooked beak, long ridged tail.",
    sources = { HERPS },
  },

  ["base.blandings_turtle"] = {
    status = "draft",                -- shell length is typical
    name = "Blanding's turtle", latin = "Emydoidea blandingii",
    lengthCm = { 18, 27 },
    weightKg = { 0.8, 1.6 },
    active = { "day" },
    seasons = "Basks early in spring. Females nest late May to early July (10 to 15 eggs). Males mature at 12 years, females at 18.",
    diet = "Crayfish, insect larvae, leeches, small fish, frogs, algae, duckweed.",
    eatsCrops = {},
    behaviour = "Threatened in Ontario. Walks far over land between wetlands (one went over 6 km in a day), so roads are a big danger.",
    deterredBy = {},
    habituates = nil,
    trustFoods = {},
    habitat = "Shallow, plant-rich wetlands with firm bottoms.",
    looks = "High domed dark shell with pale flecks, and a bright yellow chin and throat: it looks like it's smiling.",
    sources = { HERPS },
  },

  ["base.garter_snake"] = {
    status = "draft",                -- adult length is typical
    name = "Eastern garter snake", latin = "Thamnophis sirtalis sirtalis",
    lengthCm = { 45, 100 },
    weightKg = { 0.05, 0.15 },
    active = { "day" },
    seasons = "Comes out in early April and gathers to mate; 10 to 30 live young born each August.",
    diet = "Frogs, salamanders, earthworms, small fish, mice.",
    eatsCrops = {},
    behaviour = "Harmless and common; basks in gardens. Gives birth to live young.",
    deterredBy = {},
    habituates = nil,
    trustFoods = {},
    habitat = "Grassy places, wetlands, woods and gardens.",
    looks = "Slim dark snake with three yellow stripes running its length.",
    sources = { HERPS },
  },

  ["base.milksnake"] = {
    status = "draft",                -- length is typical
    name = "Eastern milksnake", latin = "Lampropeltis triangulum",
    lengthCm = { 60, 100 },
    weightKg = { 0.1, 0.4 },
    active = { "night" },            -- hides by day
    seasons = "Lays eggs in rotting logs, compost piles or burrows.",
    diet = "Almost only small rodents: mice and shrews.",
    eatsCrops = {},
    behaviour = "Lives around barns because that's where the mice are: a farmer's friend. Special Concern in Ontario. Harmless.",
    deterredBy = {},
    habituates = nil,
    trustFoods = {},
    habitat = "Barns, old fields, rock piles.",
    looks = "Grey-tan snake with red-brown blotches edged in black, and a Y or V mark on the back of its head.",
    sources = { HERPS },
  },

  -- Garden helpers. Toads eat slugs and rest in moist shelter out of the sun.
  -- https://extension.umn.edu/garden-and-home/yard-and-garden/yard-and-garden-insects/slugs
  -- https://extension.psu.edu/programs/master-gardener/counties/allegheny/news/toads-a-welcome-garden-partner
  -- Straw can shelter slugs by keeping the ground damp. No game penalty for mulch.
  -- https://extension.colostate.edu/resource/slugs/
  ["base.american_toad"] = {
    status = "draft",                -- length and weight are typical
    name = "American toad", latin = "Anaxyrus americanus",
    lengthCm = { 5, 9 },
    weightKg = { 0.02, 0.07 },
    active = { "dusk", "night" },
    seasons = "Trills in the evening from early May. Eggs hatch in 3 to 13 days; toadlets about 40 days later.",
    diet = "Garden pests: mosquitoes, grubs, slugs, insects.",
    eatsCrops = {},
    behaviour = "Lives on land and comes to water only to breed. A great garden helper. Its tadpoles taste bad to predators.",
    deterredBy = {},
    habituates = nil,
    trustFoods = {},
    habitat = "Almost anywhere, including gardens; needs a pond to breed.",
    looks = "Warty brown toad with big bumps behind the eyes and a pale belly.",
    sources = { HERPS },
  },

  ["base.spring_peeper"] = {
    status = "draft",                -- weight is a typical figure
    name = "Spring peeper", latin = "Pseudacris crucifer",
    lengthCm = { 2, 3.5 },
    weightKg = { 0.003, 0.005 },     -- typical
    active = { "dusk", "night" },
    seasons = "One of the first frogs heard in spring: calls from early April to July. Winters just under the leaf litter.",
    diet = "Tiny insects and spiders.",
    eatsCrops = {},
    behaviour = "Tiny but loud: a chorus of high 'peep' calls from woodland pools on spring nights.",
    deterredBy = {},
    habituates = nil,
    trustFoods = {},
    habitat = "Woods and shrubs next to temporary spring pools.",
    looks = "Tiny tan frog with a dark X on its back and sticky toe pads.",
    sources = { HERPS },
  },

  ["base.green_frog"] = {
    status = "draft",                -- length is typical
    name = "Green frog", latin = "Lithobates clamitans",
    lengthCm = { 5, 10 },
    weightKg = { 0.02, 0.08 },
    active = { "day", "night" },
    seasons = "Calls all summer, mostly early morning; breeds June and July.",
    diet = "Beetles, spiders, snails, minnows.",
    eatsCrops = {},
    behaviour = "Its call sounds like a plucked loose banjo string. A rare blue form lacks the yellow skin colour.",
    deterredBy = {},
    habituates = nil,
    trustFoods = {},
    habitat = "Ponds, lakes and streams with plants: almost any fresh water.",
    looks = "Green-brown frog with a bright green upper lip, big round eardrums and ridges along its back.",
    sources = { HERPS },
  },

  ["base.leopard_frog"] = {
    status = "draft",                -- weight is a typical figure
    name = "Northern leopard frog", latin = "Lithobates pipiens",
    lengthCm = { 5, 9 },
    weightKg = { 0.02, 0.05 },       -- typical
    active = { "day", "night" },
    seasons = "Breeds in spring ponds; tadpoles turn into frogs in August or later. Hunts in wet meadows all summer.",
    diet = "Insects and other small animals.",
    eatsCrops = {},
    behaviour = "Leaps away in long zig-zag jumps when disturbed.",
    deterredBy = {},
    habituates = nil,
    trustFoods = {},
    habitat = "Ponds, marshes and wet meadows.",
    looks = "Slim green or brown frog covered in round dark spots ringed with lighter edges.",
    sources = { HERPS },
  },

  ["base.red_backed_salamander"] = {
    status = "draft",                -- size and diet are typical
    name = "Eastern red-backed salamander", latin = "Plethodon cinereus",
    lengthCm = { 6, 12 },
    weightKg = { 0.001, 0.002 },
    active = { "night" },
    seasons = "Under logs and stones from spring to autumn; deeper in the soil in winter.",
    diet = "Tiny insects, mites and worms in the leaf litter.",
    eatsCrops = {},
    behaviour = "Needs no pond at all: lays eggs on land and the young hatch as tiny adults. Has no lungs; breathes through its skin.",
    deterredBy = {},
    habituates = nil,
    trustFoods = {},
    habitat = "Mature woods with moist rich soil; under logs.",
    looks = "Slim dark salamander with a red-orange stripe down its back (some are all dark grey).",
    sources = { HERPS },
  },
}
