-- data/places.lua: the places around the county beyond the farm and the
-- village: two neighbouring farms and two wild areas. Their ground is in
-- src/map.lua (each is a band of rows, like the village); this says what
-- each one is called and what Thea finds there.
--
-- Names are suggestions in Hans's lore doc (plain landscape names, like the
-- County's own). Change them here and in data/overworld.lua.
-- Stand-in box art until ChatGPT draws them. No people or animals here yet:
-- that comes in a later step.
--
-- Each place:
--   region  = its band of rows in src/map.lua (map.regions)
--   name    = shown on the area map and when Thea arrives
--   arrive  = what she notices on arrival
--   leave   = what she notices back on the road
--   wild    = true: she keeps a tool in hand here to fend animals off (data/tools.lua "defence")
--   rocky   = true: a bare limestone shore (stone banks, no cattails)
--   fossils = true: its "e" boulders are flat slabs full of fossils
--   northShore = true: the lake lies beyond its north edge instead
--   dunes   = true: sand hills. "r" is dune grass on sand, which Thea can walk through
--   orchard = true: its "t" trees on mown grass are fruit trees, all alike
--   shore   = true: the lake lies beyond its south edge (no woods there)
--   plan    = a big place's ground as a list of steps (src/place_plan.lua), instead of:
--   ground  = its map, one letter a tile:
--     l = yard grass    d = dirt lane     a = wild grass (tall)
--     v = vegetable rows (someone else's: look, don't pick)
--     x = bare, packed field              b = sand        ~ = water
--     r = reeds and cattails              t = a wild tree (cedars and such)
--     k = a beehive     J = a stopped tractor   U = a grain bin
--     L = a driftwood log                 G = a gatepost
--     . = flat limestone, the bare rock of the shore
--     Z = the road out (back to the area map)
--     c = cobbled street   s = a stone square
--     1 to 9 = buildings: a town's own are in its "buildings"; 4 to 7 (the
--     farms') are in buildings below
-- buildings: the numbered buildings in these places (digits in the map
-- layout; 1 to 3 are the village's, in data/village.lua).
--   wall, roof, trim = palette colour names (data/palette.lua)
-- looks: things Thea can face and look at (A), by their letter on the map.

local data = {
  places = {
    ["base.willowbend"] = {
      region = "willowbend", name = "Willowbend Farm",
      arrive = "Willowbend Farm. Neat rows, buzzing hives and a hedge full of birds.",
      leave = "Back on the road. The village is east along it.",
      hills = { { 92, 68, 26, 2.5 } },
      -- about 6 acres: a busy market garden: many small beds, each its own, with hedges, hives, a sheep field and a willow pond
      plan = { w = 112, h = 94, wild = 3,
        -- the lanes: in from the road, and round the garden
        { "d", 1, 23, 104, 2 }, { "d", 40, 25, 2, 62 }, { "d", 76, 25, 2, 62 }, { "d", 6, 54, 70, 2 },
        { "Z", 1, 23, 1, 2 }, { "G", 1, 22 }, { "G", 1, 25 },
        -- the yard: farmhouse and sheep barn
        { "4", 11, 11, 6, 6 }, { "d", 12, 17, 1, 6 }, { "5", 26, 13, 5, 4 }, { "d", 28, 17, 1, 6 },
        { "t", 6, 8 }, { "t", 20, 8 }, { "t", 36, 10 }, { "t", 20, 19 },
        -- the beds: two rows deep, with a path all round each (more would be slow to draw)
        { "v", 6, 29, 32, 24 }, { "l", 6, 31, 32, 2 }, { "l", 6, 35, 32, 2 }, { "l", 6, 39, 32, 2 }, { "l", 6, 43, 32, 2 }, { "l", 6, 47, 32, 2 }, { "l", 6, 51, 32, 2 },
        { "l", 16, 29, 1, 24 }, { "l", 27, 29, 1, 24 },
        { "v", 44, 29, 30, 24 }, { "l", 44, 31, 30, 2 }, { "l", 44, 35, 30, 2 }, { "l", 44, 39, 30, 2 }, { "l", 44, 43, 30, 2 }, { "l", 44, 47, 30, 2 }, { "l", 44, 51, 30, 2 },
        { "l", 58, 29, 2, 24 },
        { "v", 6, 60, 32, 26, down = 3 }, { "l", 21, 60, 2, 26 },
        -- hedges left wild for the birds, the hives, and clover resting a year
        { "a", 44, 58, 30, 2 }, { "t", 44, 58, 30, 1, across = 5 }, { "a", 44, 62, 30, 24 }, { "t", 58, 73 },
        { "k", 44, 20, 25, 1, across = 4 }, { "a", 44, 6, 60, 12 }, { "t", 60, 11 }, { "t", 88, 9 },
        -- the sheep field, and the pond
        { "f", 81, 29, 25, 26, edge = true }, { "l", 81, 40, 1, 3 }, { "t", 95, 38 },
        { "r", 84, 62, 18, 14 }, { "l", 84, 62, 18, 14, chance = 0.4 }, { "~", 86, 63, 14, 12 }, { "~", 88, 62, 10, 14 },
        { "a", 81, 79, 28, 12 }, { "t", 82, 80, 26, 10, chance = 0.15 }, { "L", 82, 69 },
      },
    },
    ["base.greystone"] = {
      region = "greystone", name = "Greystone Acres",
      arrive = "Greystone Acres. Wide, empty fields, and machines that haven't moved in years.",
      leave = "Back on the road. Home is up to the north-west.",
      hills = { { 100, 60, 34, 1.5 } },
      -- about 6 acres: wide bare fields that go on and on, with weeds and trees creeping in and the machines where they stopped
      plan = { w = 131, h = 82, wild = 2,
        -- the lanes: in from the road, and one straight down to the back fields
        { "d", 1, 20, 126, 2 }, { "d", 64, 22, 2, 56 },
        { "Z", 1, 20, 1, 2 }, { "G", 1, 19 }, { "G", 1, 22 },
        -- the yard: farmhouse, the huge shed, and a row of grain bins
        { "6", 9, 10, 6, 4 }, { "d", 12, 14, 1, 6 }, { "7", 26, 10, 10, 4 }, { "d", 31, 14, 1, 6 },
        { "U", 42, 11 }, { "U", 45, 11 }, { "U", 48, 11 }, { "U", 51, 11 }, { "J", 38, 17 },
        -- three enormous fields, packed hard
        { "x", 5, 25, 57, 53 }, { "x", 68, 25, 58, 53 }, { "x", 58, 5, 68, 13 },
        -- what's coming back by itself: weeds, then the first young trees
        { "a", 5, 25, 57, 53, chance = 0.05, on = "x" }, { "a", 68, 25, 58, 53, chance = 0.05, on = "x" },
        { "a", 14, 60, 18, 12, chance = 0.8 }, { "a", 18, 57, 9, 18, chance = 0.8 }, { "t", 20, 63 }, { "t", 25, 67 },
        { "a", 84, 34, 14, 10, chance = 0.8 }, { "t", 90, 38 }, { "a", 104, 56, 22, 22, chance = 0.7 }, { "t", 106, 58, 18, 18, chance = 0.08 },
        -- the machines, where they stopped
        { "J", 22, 38 }, { "J", 48, 52 }, { "J", 79, 66 }, { "J", 101, 30 }, { "J", 88, 11 }, { "e", 66, 47 },
      },
    },
    ["base.heron_marsh"] = {
      region = "marsh", wild = true, name = "Heron Marsh",
      arrive = "Heron Marsh. Cedars, cattails and the smell of mud. Something splashes.",
      leave = "Back out of the cedars.",
      ground = {
        "tatattatatttatatatattatattatat",
        "aatataaaaataaaaaataaaatataaata",
        "taaaaaaaaaaaaarrraaaaaaaaaaaat",
        "aaaaataaaaaarr~~~rraaaaataaaaa",
        "aataaaaaaaar~~~~~~~raaaaaaaata",
        "taaaaaaaaarr~~~~~~~~rraaataaaa",
        "Zdddddddaar~~~~~~~~~~raaaaaaat",
        "Zdddddddaar~~~~~~~~~~rraaataaa",
        "taaataaddaarr~~~~~~~~~raaaaaaa",
        "aaaaaaaadaaar~~~~~~~~raaaaataa",
        "aataaaaadaaaarr~~~~~rraaaaaaaa",
        "taaaaaaadddaaarrrrrraaataaaaat",
        "aaaataaaaadaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaadddddaaaaaataaaatata",
        "tataaaaaaaaaaadaaaaaaaaaaaaaaa",
        "aaaaatatttaaaadaaatattataaaata",
        "aaatattttaaaaaaaaaaattttaaaatt",
        "tataatattataaaaataaatattataata",
        "ttatattttttattatattttattttatta",
        "tttttttttttttttttttttttttttttt",
      },
    },
    ["base.sandbar_point"] = {
      region = "sandbar", wild = true, name = "Sandbar Point", shore = true,
      arrive = "Sandbar Point. Wind, waves and warm sand. Gulls wheel overhead.",
      leave = "Back up from the shore. The road north leads to the village.",
      ground = {
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaataaaaaataaaaaaaataaaaataaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaabbbaaaaaaaaabbbbaaaaaaa",
        "aaaaabbbbbbbaaaaaabbbbbbbaaaaa",
        "aaaabbbbbbbbbbaabbbbbbbbbbaaaa",
        "Zdddbbbbbbbbbbbbbbbbbbbbbbbbaa",
        "Zdddbbbbbbbbbbbbbbbbbbbbbbbbba",
        "aaabbbbbbbLbbbbbbbbbbbbbbbbbbb",
        "abbbbbbbbbbbbbbbbbbbbLbbbbbbbb",
        "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
        "bbbbbbLbbbbbbbbbbbbbbbbbbbbbbb",
        "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
        "bbbbbbbbbbbbbbbbbbbbbbbbbLbbbb",
        "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
        "~~bbbbbbbbbbbbbbbbbbbbbbbbbb~~",
        "~~~~~bbbbbbbbbbbbbbbbbbbb~~~~~",
        "~~~~~~~~~~bbbbbbbbbbb~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
      },
    },
    ["base.cedar_hollow"] = {
      region = "cedar_hollow", wild = true, name = "Cedar Hollow",
      arrive = "Cedar Hollow. Cool and green under the cedars. A woodpecker knocks somewhere.",
      leave = "Back out of the woods onto the road.",
      ground = {
        "tttttttttttttttttttttttttttttt",
        "ttatttattttatttttatttttattttat",
        "tattaatttaaattrrr~~~rrtttattat",
        "ttaaaaataaaaarr~~~~~~rttaaattt",
        "tattaaaaaaaaar~~~~~~~raaaaattt",
        "ttaaaLaaaaaaaar~~~~~rraaaaaatt",
        "taaaaaaaaaaaaaarrrrraaaaLaaatt",
        "Zddddddddaaaaaaaaaaaaaaaaaaatt",
        "Zddddddddddddddddddddaaaaaaatt",
        "taaataaaaaaaaaaaaaaddaaataaatt",
        "ttaaaaaataaaaaaaaaaddaaaaaaatt",
        "tttaaaaaaaaaataaaaaddddddaaatt",
        "ttaataaaLaaaaaaaaaaaaaaadaaatt",
        "tttaaaaaaaaaaataaaaaaaaadaaaat",
        "ttaaaaataaaaaaaaaataaaaadaaatt",
        "tttaattaaaaaaaaaaaaaaaaaaaattt",
        "ttttaaaaattaaaaaattaaaaaaatttt",
        "ttttttaatttttaaattttttaatttttt",
        "tttttttttttttttttttttttttttttt",
        "tttttttttttttttttttttttttttttt",
      },
    },
    -- two more towns, smaller than Bramblewick (nobody lives here yet)
    ["base.gull_harbour"] = {
      region = "gull_harbour", name = "Gull Harbour",
      arrive = "Gull Harbour. Boats knock against the dock and the gulls argue over everything.",
      leave = "Back on the road. The dunes are east, and home is a long way south-west.",
      northShore = true,
      ground = {
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "bbbb333bbb~~~~~~~~bbbbbbbbbbbb",
        "bbbb333bbbbbLbbbbbbbbbbbLbbbbb",
        "llll333lllllllllllllll22222lll",
        "llll333llllll111111lll22222lll",
        "GlllllllllllL111111lll22222lll",
        "Zcccccccccccc111111lll22222lll",
        "Zccccccccccccccccccccccccccccl",
        "Glllllllllllllccccclllllllllll",
        "llllllllllllllssssslllllllllll",
        "llllllllllllllssssslllllllllll",
        "lllllllllllllllllllllllllllllt",
        "lltllllllllllllllllllllltlllll",
        "llllllllllllllllllllllllllllll",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "atatatatatatatatatatatatatatat",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "tatattatatttatatatattatattatat",
        "tttttttttttttttttttttttttttttt",
      },
      buildings = {
        [1] = { id = "base.harbour_store", art = "r_bait_shop", name = "Bait and tackle", wall = "lake_light", roof = "lake_dark", trim = "cream",
                closed = "Bait and tackle. A hand-written sign: \"Gone fishing.\"" },
        [2] = { id = "base.harbour_chapel", art = "r_church", name = "Harbour chapel", wall = "cream", roof = "fur_dark", trim = "fence_dark",
                closed = "A white chapel by the water. The door is locked, but the bell rope sways." },
        [3] = { id = "base.boathouse", art = "r_boathouse", name = "Boathouse", wall = "fence", roof = "barn_dark", trim = "cream",
                closed = "An old boathouse. Through the gap in the doors: a canoe, upside down." },
      },
    },
    -- The woods just north of the farm (Hans, 2026-12-08): the first wild
    -- area with real hills, a creek and wildlife to find. Reached from the
    -- area map (Hans: not through the farm's fence), by a short lane north
    -- off the road at home's gate. The road out (Z) is on its west side,
    -- between two gateposts (G), and runs east into the trail.
    -- The name is a suggestion.
    --   , = forest floor     t = a tree      d = the trail     a = a sunny glade
    --   ~ = the creek and the beaver pond    + = stepping stones across it
    --   r = reeds    e = a boulder    p = a mossy log    V = an old dead snag
    --   I = a fox den    F = a beaver lodge    G = a gatepost    Z = the road out
    -- hills = { col, row, how far it reaches (tiles), how high (levels) }.
    -- They're added together and smoothed (src/map.lua groundHeight), and
    -- flatten out near water so the creek stays in its valley. Thea can
    -- climb one level per tile, so a hill steeper than that is a bluff she
    -- has to walk around (the lookout in the north-east has a gentle side).
    ["base.north_woods"] = {
      region = "north_woods", wild = true, name = "North Woods",
      arrive = "Into the North Woods. A creek chatters somewhere ahead. The way back out is the road past the signpost.",
      leave = "Out of the woods. Home is just south, down the lane.",
      sign = { 3, 25 },  -- a signpost by the road out: { col, row }, rows counted from its top
      ring = 13,         -- woods drawn 13 tiles deep around it (8 elsewhere), so the view never runs out
      lift = 1.8,        -- hills drawn 1.8x taller than the farm's (the rules don't change)
      shade = 2.2,       -- hillsides shaded more strongly than the farm's (1.7), so the slopes read
      maxHeight = 12,    -- hills may reach 12 levels here (7 elsewhere): Lookout Hill is about 10
      hills = {
        { 57, 13, 13, 10 }, { 47, 17, 7, 4 }, { 40, 20, 6, 2.5 },   -- Lookout Hill, and the shoulders the trail climbs
        { 12, 8, 10, 6 }, { 24, 6, 8, 5 }, { 34, 5, 7, 4 },         -- the north ridge
        { 8, 46, 10, 6 }, { 18, 52, 7, 3 },                         -- Fox Hill, south-west
        { 66, 42, 9, 6 }, { 60, 52, 6, 3 },                         -- the east rise behind the pond
        { 30, 46, 7, 3 }, { 24, 36, 5, 2 },                         -- low rises in the middle
      },
      ground = {
        "ttttttttttttr~~~tttttttt,ttttttttttttt,t,ttttttttt,ttttttttttttttttttttt",
        "tttttt,t,tttr~~~ttttt,t,,ttttttttttt,,t,t,t,,ttt,tttttttt,ttttt,t,,,,ttt",
        "tttt,ttt,tt,t~~~~t,t,ttt,tttttttttttt,tttt,,,t,,,,t,,ttttttttttt,t,t,t,t",
        "tt,,,,t,t,,,,~~~~,,,,,,t,,ttt,,,,,,,,,,,,,tt,ttt,,,,,,,,t,,,,tt,,,,,tttt",
        "t,t,t,,,,,t,r~~~~t,,,t,t,,,,,,,,t,,,,t,,,t,,,,,,tt,t,,,t,,,,,,t,t,,,,t,t",
        "ttt,,t,,,,,,,,~~~,,t,,,,,,,t,t,,,,,,,,,,tt,,,,t,,,,t,,tt,,e,,,,t,t,t,ttt",
        "t,tt,,,,,,,e,,~~~,,,,,t,,t,,,t,t,,,,,t,,,t,,,,t,,,t,,,,,tt,,,,tt,,,t,ttt",
        "ttt,,,,,,,,e,,~~~,,,,,,,,,,,t,,,t,,,,,t,,t,,,,,,,t,,,,,,a,,,,,,,,tt,t,tt",
        "t,tt,t,,t,,,,,t~~,,,,ta,,t,,,,,,,,t,,t,,,,,t,,t,,tt,t,taaaea,,,,,ttt,tt,",
        "ttt,ttt,,,t,,,tr~traaaaa,,tt,,,,,,t,,,ttt,,,,,,t,t,,,,aaaaaaaa,tt,,t,ttt",
        "t,t,,,,,,,,,,t,,~~aaaaaaa,t,,,t,,,tt,,,,,,,,,,,,,,,e,,aaaaaaaa,,,tt,,ttt",
        "t,tt,,,,,,t,,t,,,~~araaaa,t,t,,,,t,,,t,,,,tttt,,,,,,,,adddaaa,,,,,,t,ttt",
        "t,tt,,tt,t,,,,,,,~~~aaaaa,,,,t,,tt,,,,,,,t,,,,,t,,,,,,dddaaaa,e,,,,,t,tt",
        "tttt,t,,,,,,,t,,r,~~~aaa,,,,t,,,,tttt,,,,t,,t,,,t,,t,ddda,,,,t,,,t,,,t,t",
        "ttt,tt,t,,,,t,,tt,~~~~r,,,,t,,t,t,,t,,,,,,,tt,,,t,,ddddee,,,,,,,,,,t,,tt",
        "ttt,tt,,,,,,,,t,t,~~~~~r,,,,tt,,tttt,,t,,,,t,,,,,,ddd,,,,,,,,,,,t,,,tttt",
        "ttttttt,,,,,,tt,,,,~~~~~,t,ttt,tt,,,,,,,,t,,,,,,dddd,,,,,,,,t,,,,,,,,ttt",
        "ttt,t,,,t,,,,tt,,tt,~~~~~,,,tt,,t,,,,,,,,,,,,,dddd,e,,,,,,,,e,,tt,,,,ttt",
        "ttt,,t,,,,,,,,t,,t,rr,~~~~,rt,tt,,t,,,tt,,,,dddd,,,,,,,,,,,t,,,,t,,,,t,t",
        ",ttt,t,,,tttt,,t,t,,d,,~~~~r,tt,t,,,,,,,t,dddd,,,,,,,,,,,e,t,,,,,,,,tt,t",
        "t,,,t,,t,,,,,,t,,,,,d,,,,~~r,,tt,,,,t,,,dddd,,,,,,,,,t,,,,,,,t,,,,,,tt,t",
        "tt,,,ttV,t,tt,,,,,,,d,,,,t~~,,t,t,,,,,dddd,,,,,,,,,,t,,,,,,t,,,tt,tt,ttt",
        "ttt,,t,tt,,,,,,,t,,,dd,,ttr~,rttt,,,dddd,,,,,,,tt,t,t,,,,,,,,,,,tt,t,,,t",
        ",,,,,,,tt,,tt,,t,,,,,d,,,,r~~,,,,ddddd,,,,,,,,,,t,t,t,,,,t,,,,t,,t,,,ttt",
        ",,,,,,,t,,,tt,,t,,,,,d,,dddd++,,ddd,,,,,,,,,,,,,t,,,,tt,tt,,,,ttt,,,,ttt",
        "G,,,,,,,,,,,,,,,,ddddddddd,,++,d,,,d,,,,,,,,p,,,,,,,,,,,tt,,,,Vt,,,,,,,t",
        "Zdddddddddddddddddd,,,,,,,,,~~~,,,,d,,,,,,,tt,,,,,t,t,,,,,,,t,at,,,,,tt,",
        "Zddddddddddddd,,,,,,,,,,,,,,~~~~raadaea,,tt,,,tt,,,tt,,,,,,,,aaaaa,,,ttt",
        "G,,,,,,,,,,,,d,,,,,,,,,,,,,r,~~~araadaa,,t,,,tt,,,,,,,,t,,,,aaaaaaaat,,t",
        ",,,,,,,,,,,,,d,,,,,,tt,,,,,,,~~~~aaadaaat,t,ttttt,,,t,,,t,,,aaaaaaa,tttt",
        "t,tt,,t,,,,,,d,,,,t,t,,,,t,,,,~~~raadaaa,,,,,t,,,t,t,,t,t,,taaaaaaa,,t,t",
        "tttt,,t,,,t,,d,,,ttt,,,,,,,,,,~~~~aadaa,,,,,,,,,t,,,,,,,,,,taaaaaaa,,ttt",
        "t,t,,t,,,,,,,d,,,t,,,,,,,,,,,pt~~~,ad,,,t,t,,,,,t,,,,,,t,,,t,,a,,t,,,t,t",
        "tttt,tt,t,,,,d,,,,,,,t,,ttt,tttr~~~d,,,,,,,t,,,t,t,,,,tt,t,,,,,,,t,t,,tt",
        "t,t,t,t,,t,,dd,,,t,t,,,,t,,,,,t,t,~~~,,,,,,,tt,,,,t,,,,t,t,t,,,ttt,,,ttt",
        "ttt,,,,,,,a,d,,,,,,,,,t,,,,,t,,,,rr~~~,rt,,,,t,,t,,,t,,,,,,,,t,,t,,,,,,t",
        "ttt,t,tt,aaada,,tt,,,,tt,,,,,,tt,,,r,~~~,,t,t,t,tt,t,t,,,t,,,t,,,t,ttt,t",
        "t,t,t,t,aaIaaaaa,,t,,,,,,,,,,,,,,t,,dr~~~~~r,t,t,t,,t,,,,,,,,,,,,,,t,t,t",
        "tt,,,,,aaaaaaaaa,,t,,,,t,tttt,,,t,t,d,,~~~~~~,r,rrrrrrr,,,,,t,,,,,,,,t,t",
        "ttt,,,,aaaaaaaaaa,,,,,,t,,,,,,t,,,t,d,,,~~~~~~rr~~~~~F~rr,,t,,,,,,,t,t,t",
        "ttt,,,,aaaaaaaaaa,,tt,t,,,,,t,,,,,t,,d,,,~~~~~~~~~~~~~~~~r,t,t,,,,,,,t,t",
        "tt,t,,,aaaaaaaaa,,,,t,,t,t,t,,,,,,,,,d,,,rt~~~~~~~~~~~~~~rr,,,,,e,,,,ttt",
        "tt,,,,,,,aaaaa,tt,,t,,,,,,t,,,t,,,,t,dd,,trtr~~~~~~~~~~~~~r,,,t,,,,e,t,t",
        "tt,,,,,,,a,aa,,t,t,t,,t,,,,,,,,t,,t,,,dd,,,,r~~~~~~~~~~~~~r,,,,,tet,,ttt",
        "ttt,,,,,,t,,,t,,,p,,,t,,tt,t,,,,,t,t,,,dd,,tr~~~~~~~~~~~~~rt,t,,,e,,,ttt",
        "ttt,,,,,,,,,,t,,,,,tt,,t,,t,,,,,,,,,,,,,dd,,r~~~~~~~~~~~~~,,,tt,,ttt,ttt",
        "tttt,tt,,,,,,,,,,t,,,t,,,,tt,,,,t,,,,t,,add,rr~~~~~~~~~~~r,,,t,,,t,,,ttt",
        "ttt,,t,,,t,t,,,ttttt,,,,,,,t,,,t,t,,aaaaaadd,r,r~~~~~~rrrrttt,,t,t,,,ttt",
        "tttt,,,,,t,,t,,t,t,,,,,,t,t,,,,tttt,aaaaaaadd,,trrrrrr,ttt,,,,,,,,,ttttt",
        "ttt,,,,t,t,,,,t,,,t,ttt,,ttt,t,tttt,aaaaaaa,,,,,,,t,,,,t,,,,,,,,t,,,,,tt",
        "ttt,,,,,,,,,t,,t,t,,,,,,,,,t,t,t,ttaaaaaaaa,,,,,,t,,,,,t,,,,,t,,t,,tt,,t",
        "ttttt,,,t,,t,,,,tt,,,,,,,e,tt,,,,,,,taaaaa,,,,,t,,,,,,,t,,ttt,,t,,,,,,tt",
        "ttt,,,,,,,ttt,,,,t,,t,,,,,,,t,t,,,,,,,,,at,t,,t,t,,,t,ttttt,,tt,,t,t,t,t",
        "tt,tt,tttt,tt,,ttt,,,tttt,t,tttttttt,t,,tttt,t,,t,,,tttttttttttttttt,ttt",
        "ttttt,tt,tttttttt,t,tttttttt,t,tt,tt,,tttt,t,ttttt,t,ttt,ttttttttt,t,ttt",
        ",t,ttt,tttttttttttttttttttttttttttt,tttttttt,ttttttttttttttttttttttttttt",
      },
    },
    -- Two more neighbours (Hans, 2026-12-09: "add a couple of farms"), close
    -- to home. Names are suggestions; Saltwind is the shepherd Kesta's farm in
    -- the lore doc. Nobody lives here yet.
    --   p = a sheep pasture (short, grazed grass)   o = an apple tree in a row
    --   k = a beehive   U = a grain bin   1 to 3 = their buildings (below)
    ["base.saltwind"] = {
      region = "saltwind", name = "Saltwind Farm",
      arrive = "Saltwind Farm. Sheep dot the hill above the bay, and the wind smells of salt and wool.",
      leave = "Back on the lane. Home is a short walk east.",
      hills = { { 78, 34, 36, 5 }, { 26, 46, 24, 2.5 } },
      -- about 6 acres: one great sheep hill above the bay, stone-dotted, with hay, a lambing field and a long beach
      plan = { w = 130, h = 80, wild = 3, shore = true,
        -- the lanes: in from the road, and down to the beach
        { "d", 1, 23, 58, 2 }, { "d", 44, 25, 2, 41 },
        { "Z", 1, 23, 1, 2 }, { "G", 1, 22 }, { "G", 1, 25 },
        -- the yard: cottage, wool barn and dye house
        { "1", 8, 12, 5, 5 }, { "d", 10, 17, 1, 6 }, { "2", 22, 11, 7, 6 }, { "d", 25, 17, 1, 6 }, { "3", 38, 12, 4, 5 }, { "d", 40, 17, 1, 6 },
        { "t", 5, 7 }, { "t", 17, 8 }, { "t", 33, 7 }, { "t", 47, 13 },
        -- the sheep hill, nibbled short, with stones showing through
        { "f", 58, 8, 64, 48, edge = true }, { "l", 58, 23, 1, 3 }, { "l", 88, 55, 3, 1 }, { "a", 59, 9, 62, 46, chance = 0.06 },
        { "e", 59, 9, 62, 46, chance = 0.006 }, { "t", 70, 16 }, { "t", 104, 21 }, { "t", 96, 47 },
        -- the lambing field, and hay above the shore
        { "f", 6, 30, 34, 16, edge = true }, { "l", 39, 36, 1, 3 }, { "t", 15, 36 },
        { "a", 6, 50, 34, 13 }, { "a", 48, 59, 74, 6 },
        -- the beach and the bay, in and out along the shore
        { "a", 1, 66, 130, 2 }, { "b", 1, 68, 130, 5 }, { "b", 24, 66, 30, 2 }, { "b", 84, 67, 26, 1 },
        { "~", 1, 73, 130, 8 }, { "~", 1, 71, 18, 2 }, { "~", 8, 70, 7, 1 }, { "~", 60, 72, 24, 1 }, { "~", 64, 71, 14, 1 }, { "~", 108, 71, 23, 2 }, { "~", 116, 70, 15, 1 },
        { "L", 30, 69 }, { "L", 57, 70 }, { "L", 92, 70 },
      },
      shore = true,
      buildings = {
        [1] = { id = "base.saltwind_house", art = "w_swedish", name = "Saltwind house", wall = "barn_red", roof = "fur_dark", trim = "cream",
                closed = "A red board house with white corners, bright against the grey lake. A shepherd's crook leans by the door. Nobody's in: Kesta must be up with the flock." },
        [2] = { id = "base.saltwind_barn", art = "r_barn", name = "Wool barn", wall = "barn_red", roof = "fence_dark", trim = "cream",
                closed = "The wool barn. Fleeces hang drying from the rafters, soft and smelling of lanolin." },
        [3] = { id = "base.saltwind_shed", art = "r_boathouse", name = "Lambing shed", wall = "fence", roof = "barn_dark", trim = "cream",
                closed = "A snug lambing shed, deep in clean straw. Empty for now." },
      },
    },
    ["base.applewood"] = {
      region = "applewood", name = "Applewood Orchard",
      arrive = "Applewood Orchard. Row after row of old apple trees, and the creak of a cider press somewhere.",
      orchard = true,
      leave = "Back on the lane. Bramblewick is just south.",
      hills = { { 48, 84, 40, 3.5 } },
      -- about 6 acres: five blocks of apple trees in straight rows with grass between, hives for the blossom, and a hay meadow
      plan = { w = 96, h = 112, wild = 3,
        -- the lanes: in from the road, and down between the blocks
        { "d", 1, 25, 88, 2 }, { "d", 46, 27, 2, 78 }, { "d", 6, 53, 82, 2 }, { "d", 6, 80, 82, 2 },
        { "Z", 1, 25, 1, 2 }, { "G", 1, 24 }, { "G", 1, 27 },
        -- the yard: orchard house, cider house and apple cellar
        { "1", 10, 14, 5, 5 }, { "d", 12, 19, 1, 6 }, { "2", 26, 13, 4, 6 }, { "d", 28, 19, 1, 6 }, { "3", 39, 16, 4, 2 }, { "d", 41, 18, 1, 7 },
        { "t", 6, 8 }, { "t", 21, 9 }, { "t", 34, 11 },
        -- the orchard, a tree every four tiles
        { "t", 7, 31, 37, 21, across = 4, down = 4 }, { "t", 51, 31, 37, 21, across = 4, down = 4 },
        { "t", 7, 58, 37, 21, across = 4, down = 4 }, { "t", 51, 58, 37, 21, across = 4, down = 4 },
        { "t", 7, 85, 37, 21, across = 4, down = 4 },
        -- a corner of young ground still in vegetables, and the hay meadow
        { "v", 52, 86, 34, 18, down = 3 }, { "a", 50, 6, 40, 16 }, { "t", 66, 13 },
        { "k", 50, 23, 33, 1, across = 4 }, { "e", 44, 56 }, { "L", 49, 82 },
      },
      buildings = {
        [1] = { id = "base.applewood_house", art = "w_lebanese", name = "Orchard house", wall = "sand_light", roof = "barn_red", trim = "limestone",
                closed = "The orchard house, pale stone with three tall pointed windows. Bunches of mint and thyme hang drying by the door." },
        [2] = { id = "base.applewood_press", art = "r_cider_house", art_flip = true, name = "Cider house", wall = "limestone", roof = "fence_dark", trim = "cream",
                closed = "The cider house. A big wooden press stands inside, its screw turned by hand. It smells sweet and sharp." },
        [3] = { id = "base.applewood_cellar", art = "t_cellar", name = "Apple cellar", wall = "fur_grey", roof = "grass_dark", trim = "limestone",
                closed = "A root cellar dug into the bank, its roof grown over with grass. Cold air breathes out of the door." },
      },
    },
    -- Four more farms, each growing something different, and a rocky shore
    -- (Hans, 2026-12-22: "a variety of them would be good"). Names from the lore
    -- doc. Nobody lives here yet.
    --   rows = what the "v" letter shows here: { painted sheet, pose, spring = pose,
    --   autumn = pose, winter = pose } (no winter = bare ground), scale if it needs
    --   shrinking, and every = 2 for a picture two tiles long (a grapevine).
    --   Two kinds: split = the first column of the second one.
    ["base.frostgate"] = {
      region = "frostgate", name = "Frostgate Vineyard",
      arrive = "Frostgate Vineyard. Long straight rows of vines run down the slope, and the stone cellar breathes cold air.",
      leave = "Back on the south road. Bramblewick is north.",
      hills = { { 62, 20, 62, 4 }, { 24, 12, 26, 2 } },
      rows = { { "base.farm_rows", "vine_grapes", spring = "vine_spring", winter = "vine_bare", every = 2 } },
      buildings = {
        [1] = { id = "base.frostgate_house", art = "g_stone_houses", name = "Vineyard house", wall = "limestone", roof = "fur_dark", trim = "cream",
                closed = "The vineyard house. Pruning shears hang by the door, sharp and well oiled." },
        [2] = { id = "base.frostgate_winery", art = "r_limestone_house", name = "Winery", wall = "limestone", roof = "barn_dark", trim = "fence_dark",
                closed = "The winery. Oak barrels sleep in the dark, and it smells of grapes and wet stone." },
        [3] = { id = "base.frostgate_cellar", art = "t_cellar", name = "Wine cellar", wall = "fur_grey", roof = "grass_dark", trim = "limestone",
                closed = "A cellar dug into the slope. Whoever works here worries about frost: there are straw mats stacked by the door." },
      },
      -- about 6 acres, like home (Hans, 2026-12-23): five blocks of vines, a hay
      -- meadow, a fenced pasture, a pond and a woodlot. How plans work: src/place_plan.lua
      plan = { w = 124, h = 92, wild = 4,
        { "a", 50, 6, 32, 20 }, { "t", 58, 12 }, { "t", 73, 20 },                  -- the hay meadow, two old trees left in it
        { "f", 88, 6, 30, 21, edge = true }, { "l", 100, 26, 3, 1 },               -- the pasture, with a gap to walk in by
        { "t", 94, 11 }, { "t", 111, 18 },
        -- the lanes: in from the road, and two tracks down between the vines
        { "d", 1, 31, 118, 2 }, { "d", 41, 33, 2, 54 }, { "d", 83, 33, 2, 40 }, { "d", 43, 60, 40, 2 }, { "d", 6, 60, 35, 2 },
        { "Z", 1, 31, 1, 2 }, { "G", 1, 30 }, { "G", 1, 33 },
        -- the yard
        { "1", 9, 20, 7, 5 }, { "d", 12, 25, 1, 6 }, { "2", 25, 20, 5, 5 }, { "d", 27, 25, 1, 6 },
        { "3", 39, 21, 4, 4 }, { "d", 40, 25, 1, 6 },
        { "t", 5, 14 }, { "t", 20, 12 }, { "t", 34, 15 }, { "t", 20, 27 },
        { "k", 47, 8 }, { "k", 47, 11 }, { "k", 47, 14 }, { "k", 47, 17 },
        -- the vines, every third row
        { "v", 6, 36, 33, 22, down = 3 }, { "v", 45, 36, 36, 22, down = 3 }, { "v", 87, 36, 30, 19, down = 3 },
        { "v", 6, 64, 33, 22, down = 3 }, { "v", 45, 64, 24, 16, down = 3 },
        { "e", 4, 46 }, { "e", 43, 58 }, { "e", 85, 45 }, { "e", 71, 70 },         -- stones picked out of the rows
        -- the pond, and the woodlot behind it
        { "r", 91, 62, 17, 11 }, { "l", 91, 62, 17, 11, chance = 0.35 }, { "~", 93, 63, 13, 9 }, { "~", 95, 62, 9, 11 },
        { "a", 74, 76, 47, 13 }, { "t", 76, 77, 45, 12, chance = 0.2 }, { "L", 89, 74 },
      },
      looks = {
        e = { any = "A heap of stones, picked out of the vine rows by hand. Every spring the frost pushes up more.",
              winter = "A heap of stones from the vine rows, under a cap of snow." },
      },
    },
    ["base.clover_hill"] = {
      region = "clover_hill", name = "Clover Hill Dairy",
      arrive = "Clover Hill Dairy. Clover, warm milk, and a big red barn you can see for miles.",
      leave = "Back on the mountain road. Home is a long way south.",
      hills = { { 88, 62, 34, 5 }, { 30, 74, 26, 2.5 } },
      buildings = {
        [1] = { id = "base.clover_house", art = "w_basque", name = "Clover Hill house", wall = "cream", roof = "barn_red", trim = "barn_dark",
                closed = "The dairy farmhouse, whitewashed, with red shutters and a stone arch round the door. Rubber boots in every size are lined up inside it." },
        [2] = { id = "base.clover_barn", art = "r_barn", name = "Milking barn", wall = "barn_red", roof = "fence_dark", trim = "cream",
                closed = "The milking barn. Everything is done by hand now, morning and evening." },
        [3] = { id = "base.clover_cheese", art = "bakery_cottage", art_flip = true, name = "Cheese house", wall = "cream", roof = "fur_dark", trim = "fence_dark",
                closed = "The cheese house. Round wheels of cheese sit on the shelves, getting older and better." },
      },
      -- about 6 acres: fields of grass for the cows, each with its fence and gate, hay to cut, and a duck pond
      plan = { w = 116, h = 94, wild = 3,
        -- the lanes: in from the road, and one down between the pastures
        { "d", 1, 25, 108, 2 }, { "d", 54, 27, 2, 60 }, { "d", 56, 56, 48, 2 },
        { "Z", 1, 25, 1, 2 }, { "G", 1, 24 }, { "G", 1, 27 },
        -- the yard: house, milking barn and cheese house
        { "1", 10, 13, 6, 6 }, { "d", 12, 19, 1, 6 }, { "2", 27, 13, 7, 6 }, { "d", 30, 19, 1, 6 }, { "U", 37, 16 },
        { "3", 44, 14, 5, 5 }, { "d", 46, 19, 1, 6 },
        { "t", 6, 8 }, { "t", 21, 9 }, { "t", 40, 8 }, { "t", 21, 21 },
        -- the pastures: long grass where the cows haven't been yet
        { "a", 6, 31, 44, 24 }, { "f", 6, 31, 44, 24, edge = true }, { "l", 49, 42, 1, 3 }, { "t", 17, 38 }, { "t", 36, 48 },
        { "f", 6, 60, 44, 27, edge = true }, { "l", 49, 72, 1, 3 }, { "a", 7, 61, 42, 25, chance = 0.12 }, { "t", 28, 70 },
        { "f", 60, 31, 45, 22, edge = true }, { "l", 60, 41, 1, 3 }, { "t", 72, 37 }, { "t", 95, 46 }, { "a", 61, 32, 43, 20, chance = 0.12 },
        -- hay meadows, and the bull's own little field
        { "a", 60, 6, 48, 16 }, { "t", 83, 13 }, { "a", 60, 61, 24, 26 }, { "t", 70, 76 },
        { "f", 88, 61, 20, 12, edge = true }, { "l", 95, 61, 3, 1 },
        -- the duck pond
        { "r", 89, 77, 17, 10 }, { "l", 89, 77, 17, 10, chance = 0.4 }, { "~", 91, 78, 13, 8 }, { "~", 93, 77, 9, 10 }, { "L", 87, 80 },
      },
    },
    ["base.purple_rise"] = {
      region = "purple_rise", name = "Purple Rise Farm",
      arrive = "Purple Rise Farm. Purple in every direction, and so many bees that the whole hill hums.",
      leave = "Back on the dunes road. Bramblewick is west.",
      hills = { { 50, 66, 46, 5 }, { 82, 30, 20, 2 } },
      rows = { { "base.farm_rows", "lavender", spring = "lavender_cut", autumn = "lavender_cut", winter = "lavender_cut" } },
      buildings = {
        [1] = { id = "base.purple_house", art = "g_porch_cottage", name = "Purple Rise cottage", wall = "cream", roof = "lake_dark", trim = "fence_dark",
                closed = "A cottage with bunches of lavender drying under the eaves." },
        [2] = { id = "base.purple_studio", art = "g_red_cottage", name = "Pottery studio", wall = "barn_red", roof = "fence_dark", trim = "cream",
                closed = "A pottery studio. Rows of unglazed bowls wait on the windowsill." },
      },
      -- about 6 acres: a hill of lavender in long rows, some running down and some across, with wild meadow and hives between
      plan = { w = 100, h = 106, wild = 3,
        -- the lanes: in from the road, down over the rise, and across it
        { "d", 1, 24, 92, 2 }, { "d", 48, 26, 2, 72 }, { "d", 6, 61, 86, 2 },
        { "Z", 1, 24, 1, 2 }, { "G", 1, 23 }, { "G", 1, 26 },
        -- the yard: cottage and pottery studio
        { "1", 10, 13, 7, 5 }, { "d", 13, 18, 1, 6 }, { "2", 28, 13, 6, 5 }, { "d", 31, 18, 1, 6 },
        { "t", 6, 8 }, { "t", 22, 9 }, { "t", 40, 11 }, { "t", 23, 20 },
        -- the lavender: rows across the slope, then rows straight down it
        { "v", 6, 30, 39, 28, down = 3 }, { "v", 53, 30, 37, 28, across = 3 },
        { "v", 6, 66, 38, 31, across = 3 }, { "v", 53, 66, 37, 19, down = 3 },
        -- wild meadow for the bees, and their hives
        { "a", 52, 6, 38, 14 }, { "k", 56, 21, 25, 1, across = 4 }, { "t", 61, 11 }, { "t", 80, 14 },
        { "a", 53, 89, 40, 14 }, { "t", 55, 90, 37, 12, chance = 0.08 }, { "k", 54, 87, 25, 1, across = 4 },
        { "e", 46, 45 }, { "e", 51, 77 }, { "L", 46, 64 },
      },
    },
    ["base.bramble_corners"] = {
      region = "bramble_corners", name = "Bramble Corners",
      arrive = "Bramble Corners. Pumpkins on one side, berry canes on the other, and a stack of empty baskets.",
      leave = "Back on the highway. Bramblewick is north-west.",
      rows = { { "base.crops", "base.squash/3", spring = "base.squash/1" }, { "base.farm_rows", "raspberry_fruit", spring = "raspberry", autumn = "raspberry" }, split = 62 },
      buildings = {
        [1] = { id = "base.bramble_house", art = "farmhouse", art_flip = true, name = "Bramble house", wall = "cream", roof = "leaf_dark", trim = "fence_dark",
                closed = "The farmhouse. A sign on the door says \"Pick your own. Eat a few.\"" },
        [2] = { id = "base.bramble_barn", art = "r_barn", art_flip = true, name = "Pumpkin barn", wall = "barn_red", roof = "barn_dark", trim = "cream",
                closed = "The pumpkin barn. Last year's biggest pumpkin has its own painted portrait on the wall." },
      },
      hills = { { 100, 70, 30, 3 } },
      -- about 6 acres: pumpkins on the road side, berry canes past them, a thicket nobody has ever cleared and a pond
      plan = { w = 130, h = 82, wild = 3,
        -- the lanes: in from the road, down the middle, and round by the pond
        { "d", 1, 23, 122, 2 }, { "d", 62, 25, 3, 50 }, { "d", 6, 50, 56, 2 }, { "d", 65, 53, 56, 2 },
        { "Z", 1, 23, 1, 2 }, { "G", 1, 22 }, { "G", 1, 25 },
        -- the yard: house, pumpkin barn, and the pick-your-own tables
        { "1", 9, 12, 7, 5 }, { "d", 12, 17, 1, 6 }, { "2", 26, 11, 7, 6 }, { "d", 29, 17, 1, 6 }, { "!", 40, 19 }, { "!", 43, 19 }, { "!", 46, 19 },
        { "t", 6, 7 }, { "t", 21, 8 }, { "t", 38, 9 }, { "t", 20, 19 },
        -- pumpkins (columns up to 61), with room for the vines to sprawl
        { "v", 6, 29, 52, 19, down = 3 }, { "v", 6, 55, 34, 22, down = 3 },
        -- berry canes (columns 62 and up)
        { "v", 70, 29, 50, 22, down = 3 }, { "v", 70, 58, 26, 19, down = 3 },
        -- the old bramble thicket, an old meadow and the pond
        { "a", 100, 57, 27, 22 }, { "t", 101, 58, 25, 20, chance = 0.2 },
        { "a", 56, 5, 66, 14 }, { "t", 70, 9 }, { "t", 91, 13 }, { "t", 108, 8 },
        { "r", 43, 56, 16, 12 }, { "l", 43, 56, 16, 12, chance = 0.4 }, { "~", 45, 57, 12, 10 }, { "~", 47, 56, 8, 12 },
        { "k", 45, 72 }, { "k", 49, 72 }, { "k", 53, 72 }, { "e", 66, 40 }, { "e", 41, 53 },
      },
    },
    -- The sea cave under the bluffs (2026-12-23): no road leads here, only the
    -- mouth in the rocks at Ironwood Bluffs ("mouth" above), and out again by its E.
    -- cave = no sky: no woods, weather or bugs, always dim (src/cave.lua draws it).
    -- lights = { col, row, how wide in pixels, palette colour, strength, day = daylight }
    ["base.sea_cave"] = {
      region = "sea_cave", wild = true, name = "The sea cave", cave = true, rocky = true, fossils = true,
      arrive = "", leave = "",
      lights = {
        { 14, 22, 190, "wheat_light", 0.32, day = true },     -- the way out
        { 10, 6, 170, "cream", 0.34, day = true },             -- a hole in the roof
        { 20, 11, 210, "lake_light", 0.34 },                          -- the glowing pool
        { 6, 16, 110, "lake_light", 0.28 },
      },
      looks = {
        e = { any = "Shells, all turned to stone. The whole wall was a sea floor once. Mum would have been in here for hours." },
        L = { any = "Driftwood, this far in. The big autumn storms must send waves right up the passage." },
      },
      ground = {
        "XXXXXXXXXXXXXXXXXXXXXXXXXXXX",
        "XXXXXXXXXXXXXXXXXXXXXXXXXXXX",
        "XXXXXXXX...XXXXXXXXXXXXXXXXX",
        "XXXXXX.......XXXXXXXXXXXXXXX",
        "XXXXX..e......XXXXXXXXXXXXXX",
        "XXXXX..........XXXXXXXXXXXXX",
        "XXXXX.........XXXXX....XXXXX",
        "XXXXXX.......XXXX........XXX",
        "XXXXXXXX....XXXX...~~~...eXX",
        "XXXXXXXXX...XXX...~~~~~...XX",
        "XXXXXXXXX...XX...~~~~~~~..XX",
        "XXXXXXXX..........~~~~~...XX",
        "XXXXXX.............~~~...XXX",
        "XXXX.........X..........XXXX",
        "XXX..~~......XXX.....e.XXXXX",
        "XXX.~~~~.....XXXXX...XXXXXXX",
        "XXX..~~.......XXXXXXXXXXXXXX",
        "XXXX..........XXXXXXXXXXXXXX",
        "XXXXXe.........XXXXXXXXXXXXX",
        "XXXXXXXX...L...XXXXXXXXXXXXX",
        "XXXXXXXXXX.....XXXXXXXXXXXXX",
        "XXXXXXXXXXXX...XXXXXXXXXXXXX",
        "XXXXXXXXXXXXXEXXXXXXXXXXXXXX",
        "XXXXXXXXXXXXXXXXXXXXXXXXXXXX",
      },
    },
    -- The mountain trail up to Lookout Ridge (2026-12-23), with the hot spring Hans asked
    -- for in the hollow between the two summits. The trail climbs in switchbacks, past the lookout.
    -- levels = flat shelves in the slopes; "X" here is a crag, or the rim of the pool.
    -- spring = { col, row } of the pool's middle; rest = energy it gives back per second
    -- of world time (an hour is 40 s); bench, soak = what she says.
    ["base.lookout_ridge"] = {
      region = "lookout_ridge", wild = true, name = "Lookout Ridge",
      arrive = "The mountain trail. Dad said there was something at the top worth the sore legs, and wouldn't say what.",
      leave = "Down off the mountain. The road runs south to home.",
      ring = 13, lift = 1.9, shade = 1.7, maxHeight = 14,
      hills = { { 10, 9, 17, 12 }, { 42, 7, 16, 10 }, { 26, 18, 22, 6 }, { 48, 32, 14, 5 }, { 16, 34, 13, 3.5 }, { 30, 40, 14, 2 } },
      levels = { { 25, 16, 11, 7 }, { 50, 32, 7, 5 } },
      spring = { 25, 15 }, rest = 1,
      bench = "Mum's old towel hook is still nailed to this bench. Clothes go here, dry, so there's something warm to come back to.",
      soak = "Oh, that's warm. It smells a little of stones. No wonder Dad kept it a secret (A gets me out, hold X to sink).",
      looks = {
        ["-"] = { any = "The whole of Harrowmere from up here: the bay, the gorge, and our roof, as small as a seed.",
                  night = "Lamps along the bay, and one far light, turning. I left ours on.",
                  winter = "Everything white but the bay. I can see our chimney smoking." },
        e = { any = "Bare limestone, split by a thousand winters. There's a fern growing in the crack." },
        X = { any = "This one's too steep. The stepped ones look like stairs, though." },
      },
      plan = { w = 60, h = 60, wild = 3,
        { ",", 1, 1, 60, 60 }, { "t", 1, 1, 60, 60, chance = 0.17 },
        -- above the trees: short grass, bare rock and a few bent pines
        { "l", 4, 3, 53, 20 }, { "l", line = { { 10, 24 }, { 50, 24 } }, wide = 12 },
        { "t", 4, 21, 53, 8, chance = 0.09, on = "la" },
        { ".", line = { { 6, 6 }, { 16, 5 }, { 13, 12 }, { 5, 13 } }, wide = 7 },
        { ".", line = { { 36, 6 }, { 48, 5 }, { 44, 11 } }, wide = 6 }, { ".", line = { { 9, 18 }, { 12, 20 } }, wide = 4 },
        { ".", line = { { 38, 17 }, { 43, 19 } }, wide = 4 }, { "e", 4, 4, 52, 20, chance = 0.03 },
        -- the two summits, in crags
        { "X", 5, 5 }, { "X", 8, 4 }, { "X", 11, 5 }, { "X", 6, 8 }, { "X", 9, 8 }, { "X", 13, 7 }, { "X", 5, 12 }, { "X", 10, 11 }, { "X", 7, 14 }, { ".", 13, 4 }, { "X", 14, 11 },
        { "X", 36, 5 }, { "X", 39, 4 }, { "X", 42, 5 }, { "X", 45, 4 }, { "X", 40, 8 }, { "X", 44, 8 }, { "X", 48, 6 }, { "X", 42, 11 },
        -- the trail, with its edges clear of trees
        { ",", line = { { 1, 49 }, { 20, 49 }, { 34, 45 }, { 47, 36 }, { 49, 32 } }, wide = 7 },
        { "l", line = { { 49, 32 }, { 34, 32 }, { 18, 35 }, { 12, 29 }, { 19, 24 }, { 26, 21 } }, wide = 6 },
        { "l", line = { { 48, 31 }, { 53, 34 } }, wide = 10 }, { ".", line = { { 49, 32 }, { 52, 33 } }, wide = 6 },
        { "l", line = { { 22, 15 }, { 28, 19 } }, wide = 17 }, { ".", line = { { 22, 15 }, { 25, 14 }, { 27, 17 }, { 23, 18 } }, wide = 8 },
        { "d", line = { { 1, 49.5 }, { 20, 49.5 }, { 34, 45 }, { 47, 36 }, { 48, 33 }, { 34, 32 }, { 18, 35 }, { 12, 29 }, { 19, 24 }, { 24, 21 } }, wide = 2 },
        { "-", 51, 33 },
        { "X", 23, 13, 5, 5 }, { "-", 21, 18 },
        { "Z", 1, 49, 1, 2 }, { "G", 1, 48 }, { "G", 1, 51 },
      },
    },
    ["base.ironwood"] = {
      region = "ironwood", wild = true, name = "Ironwood Bluffs",
      arrive = "Ironwood Bluffs. Flat grey stone steps down into the clearest water you've ever seen.",
      leave = "Back up from the bluffs. Bramblewick is north.",
      shore = true, rocky = true, fossils = true, lift = 1.6, shade = 2,
      shorePainting = "ironwood",      -- the shore as one painting (tools/paint_shore.py)
      shoreWinter = true,               -- and one with snow and ice
      haze = 0.5,                       -- half the usual paper haze, so the water and stone stay crisp
      hills = { { 34, 4, 10, 6 }, { 22, 2, 9, 4 }, { 45, 6, 7, 5 } },
      mouth = { 30, 10, into = "sea_cave" },   -- the sea cave's way in (the X rocks round it)
      looks = {
        e = { any = "A slab of limestone, full of little spiral shells. They're fossils: this was the bottom of a sea once.",
              winter = "A slab of limestone, glazed with ice from the spray." },
      },
      ground = {
        "ttattaaaatattttaaaataaaaataaatataaaaaaaaaaaata",
        "attataaaatatataaaaatttaatatataaaaattaaaaaattat",
        "aaatttaattaattttattVtataaaaatatataaatttttattaa",
        "aaaaaaattaaaaaaaaaaataataaatataattaaaattatataa",
        "aaataaaaaattaaaataaataataaaataattaaaaaatataaaa",
        "tattaaaaataaaaattaaaaaaaaaaaaaaaataaatttataaaa",
        "ataaaaaattaaaaaaaaaaaaaaaXaaaaaaaaXaaaaaaaaaat",
        "Gaaaaaaataaaaataaaaaaaaaaaaaaaaattaataaaaaaaaa",
        "ZdddddddtaaaaaaaaatataaaaaaXXXXXXaaaaaaaaaaaaa",
        "Zdddddddddda...aaaaaaaataaXXX.XXXaaaaataaatata",
        "Gaaaaaaaddddddd...aaaaaaaaXXX.XXX.aaXaaaaaaaat",
        "aaaaataa...dddddddd.aaaa.......XX..aaaaaaaaaaa",
        "aaaataa........dddddddd.............ataaataaa.",
        "..aaa..............dddd...........e...aaaaa...",
        ".......e......................................",
        "..............................................",
        "..............................................",
        "...........~~...........................L.....",
        "...........~.................~~~..............",
        "....................L.........~...............",
        "................e......................e......",
        ".....................................~~~......",
        ".......~~~....~~~~~................~~~~~~.....",
        "......~~~~~~~~~~~~~~........~~~...~~~~~~~~....",
        ".....~~~~~~~~~~~~~~~~.....~~~~~~~~~~~~~~~~~...",
        "....~~~~~~~~~~~~~~~~~~...~~~~~~~~~~~~~~~~~~~..",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
      },
    },
    -- the high dunes north of Sandbar Point (2026-12-22): smooth hills of sand
    -- with grass on them, a pool in the hollow and the open lake beyond
    ["base.whistling_dunes"] = {
      region = "whistling_dunes", wild = true, name = "Whistling Dunes",
      arrive = "Whistling Dunes. Hills of pale sand, and the wind humming in the grass.",
      leave = "Back out of the dunes, with sand in both boots. Sandbar Point is just south.",
      shore = true, dunes = true, lift = 1.9, shade = 0.8,
      shorePainting = "whistling_dunes",   -- the whole beach and its dunes as one painting (tools/paint_shore.py)
      shoreWinter = true, haze = 0.5,
      hills = {
        { 14, 13, 9, 3 }, { 22, 12, 10, 4.5 }, { 32, 13, 10, 4 },   -- the long back ridge
        { 28, 21, 8, 2.5 }, { 39, 18, 11, 6 }, { 48, 15, 8, 2.5 },   -- the ridge by the lake
      -- (gentle enough that no slope faces away from the camera: steeper sand showed dark cracks)
      },
      looks = {
        r = { any = "Dune grass. Dad said its roots hold the whole hill together, so we always walked around it.",
              winter = "Dune grass, dry and gold, still holding the sand down under the snow." },
        V = { any = "A dead tree, buried to its shoulders. The dune is walking, a little every year, and it doesn't go around.",
              night = "The old dead tree. The wind plays it like a flute." },
      },
      ground = {
        "atataatatattaattaaaaataattaataaaatttaaaaaaaaaaaaaaat",
        "aatataaaaaaaaaaaaataaaaaaatatttataaataaaaaaaaaatttta",
        "aataaaaaaaatbaaaaatattttattttataarrrataaaattaaattaat",
        "ataaaaaatarbrraaabbbtaattaaaaaaabrrrrtaaaaaataaaaata",
        "aaaaaaatttbbbbbbbbbbbaaaaaataaarrbbbrraabbaaatatbbbb",
        "aabbbataarbbbbbbbbbbbaaaabbbbbbrrbbbbbbbbbrtaatabbtb",
        "bbbbbbbtrrbbbbbtbbrrrbatbbbbbbbbbbbbbbbbbbrbaaabbbbb",
        "Gaaabbbbrbbbbbbbrrbrbrrbbbbbbbbbbbbbbbbbbbbrrrbbbbbb",
        "Zddddddbbbbbbbbbbbrrrrbbbbbbbrbbbbbbbbbbbbbbrbbbbbbb",
        "Zdddddbbbbbbbbbbbbbrbbbbbbbrrrrbbbbbbbbbbbbbbbbbbbbb",
        "Gaabbbbbbbbbbbbbbbrrrbbbbrrbrbbrbbbbbbtbbbbbbbbbbbbb",
        "bbbbbbbrbbbbbbbbbbbbbbbbbrrrrrrbrbbtbbbrbbbbbbbbbbbb",
        "bbbbbbbrbbbbbbbbbbbbbbbbbbbrrrrrbbbbbrrbrbbbbbbbbbbb",
        "bbbbbbbrbbbbbbbrrrbbbbbbbbbbbbrbbbbbrbrbrbbbbbbbbbbb",
        "bbbbbtbrbbbbbrrrrrbbbbbbbbbbbVbbbbbrrbbrrbbbbbbbbbbb",
        "bbbbbbbbbbbbrrrrbbbbbbbbbbbbbbbbbbbbbtrrrrrbbbbbbbbb",
        "bbbbbbbbbbbrrtrrbbtbbbbbbbbbbbbbbbbbbrrrrrbbbbrrrbbb",
        "bbbbbbbbbbb~~~~~rbbbbbbrbrrbbbbbbbbbbbbbbbbbbbrrbbbb",
        "bbbbbbbbbb~~~~~~~rbbrrbbrrbbbbbbbbbbbbbbbbbbbbrrbbbb",
        "bbbbbbbbb~~~~~~~~~rbbbbrbbrbbbbbbbbbbbbbbbbbbbrbbbbb",
        "bbbbbbbbbr~~~~~~~rbbbbrrrrrbbbbbrrbbbbbbbbbbbrbbbbbb",
        "bbbbbbbbbrb~~~~~rrbbbbbrrbbbbbrrrbbrbbbbbbbbbbbbbbbb",
        "bbbbbbbbbbrrbbbrbbbbbbrbbbbbbbrrrrrbrbbbbbbbbbbbbbbb",
        "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbrrrrbrbbbbbbbbbbbbbbb",
        "bbbbbbbLbbbbbbbbbbbbbLbbbbbbbbbrLbbbbbbbbbbbbbbbbbbb",
        "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbLbbbbbbbbbbb",
        "bbbbbbbbbbbbbbbbb~~bbbbbbbbbbbbbbbbbbbbbbbbbbbbb~~bb",
        "bbbbbbbbbbbbbbb~~~~~~bbbbbbbbbbbbbbbbbbbbbbbbb~~~~~~",
        "bbbbbbb~~~~b~~~~~~~~~~bbbbbbbbbbbbbbbb~~~~~~~~~~~~~~",
        "bbbbb~~~~~~~~~~~~~~~~~~~~~~~~~bbbbbb~~~~~~~~~~~~~~~~",
        "~bb~~~~~~~~~~~~~~~~~~~~~~~~~~~~~bb~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
      },
    },
    -- the two lighthouses, one at each end of Harrowmere (Hans, 2026-12-22: out
    -- on the points, not in town). Their rooms are in data/interiors.lua.
    ["base.west_light"] = {
      region = "west_light", wild = true, name = "Lighthouse Point",
      arrive = "Lighthouse Point. The road gives out here, and so does the land. Nothing but lake after this.",
      leave = "Back on the long road. It's a good walk home, round the mountain.",
      shore = true, rocky = true,
      buildings = {
        [1] = { id = "base.west_light_tower", art = "lighthouse_rock", name = "The old lighthouse", wall = "cream", roof = "barn_red", trim = "limestone",
                closed = "The old lighthouse. Its lamp is oil now, the way it was a hundred years ago." },
      },
      ground = {
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~...~~~~~~~......~~~~~~~~~~~~",
        ".........................~~~~~~~~~~~",
        "..........................~~~~~~~~~~",
        ".......aaaaa.......aaa.....~~~~~~~~~",
        "aaaaaaaataaaaaaaaaaaaaa.....~~~~~~~~",
        "aaaaaaaaaaaaaaaaaaaaaaaaa....~~~~~~~",
        "aaaaaaaaaaaaaaaaaaaaaaaaaa....~~~~~~",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaa...~~~~~~",
        "aaaaaaaaaaaaaaaaaaaa111aaaa...~~~~~~",
        "Gaaaaaaaaaaaaaaaaaaa111aaaa...~~~~~~",
        "Zddddddddddddddddddddddaaaa...~~~~~~",
        "Zddddddddddddddddddddddaaaa...~~~~~~",
        "Gaaaaaaaaaaaaaaaaaaaaaaaaaa...~~~~~~",
        "aaaaaaaaaaaaaaaaaaaaaaaaaa...~~~~~~~",
        "aataataaaattaaaaaaaaaaaaaa...~~~~~~~",
        "aaaaataaataaaa....aaaaaa....~~~~~~~~",
        ".......aaa.e...............~~~~~~~~~",
        "..........................~~~~~~~~~~",
        ".........................~~~~~~~~~~~",
        "~~~~~~~~....~~~~~.......~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
      },
    },
    -- (the sandy one)
    ["base.east_light"] = {
      region = "east_light", wild = true, name = "The East Light",
      arrive = "The East Light, alone at the far end of the sand. The wind never quite stops.",
      leave = "Back along the shore. Sandbar Point is west.",
      shore = true,
      buildings = {
        [1] = { id = "base.east_light_tower", art = "lighthouse_rock", name = "The East Light", wall = "cream", roof = "barn_red", trim = "limestone",
                closed = "The other lighthouse. Dad said the two of them wink at each other over the hills when nobody's looking." },
      },
      ground = {
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "bb~~~~~~~~bbbb~~~~~~bbbb~~~~~~~~~~~~",
        "bbbbbbbbbbbbbbbbbbbbbbbbbb~~~~~~~~~~",
        "bbbbbbbbbbbbbbbbbbbbbbbbbbb~~~~~~~~~",
        "aabbbbbaataaaaaaaabaaaabbbb~~~~~~~~~",
        "taaaataaaattaaaaaaaaaaaaabbb~~~~~~~~",
        "aaaaaaaaaaaaaaaaaaaaaaaaaabbb~~~~~~~",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaabbb~~~~~~",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaabbb~~~~~~",
        "aaaaaaaaaaaaaaaaaaaa111aaaabbb~~~~~~",
        "Gaaaaaaaaaaaaaaaaaaa111aaaabbb~~~~~~",
        "Zddddddddddddddddddddddaaaabbb~~~~~~",
        "Zddddddddddddddddddddddaaaabbb~~~~~~",
        "Gaaaaaaaaaaaaaaaaaaaaaaaaaabbb~~~~~~",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaabb~~~~~~~",
        "aaaaaaaaaaaaaaaaaaaaaaaaaabbb~~~~~~~",
        "ataaaattattaaaaaaaaaaaaaabbb~~~~~~~~",
        "aaaabbbbaaaLaabbbbbbbbaabbbb~~~~~~~~",
        "bbbbbbbbbbbbbbbbbbbbbbbbbbb~~~~~~~~~",
        "bbbbbbbbbbbbbbbbbbbbbbbbbb~~~~~~~~~~",
        "b~~~~~~~~~bbbbbb~~~~bbbb~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
      },
    },
    -- TEST SCENE (Hans, 2026-12-15): the wilderness laid out like the target
    -- painting (/mnt/project-files/thea/gemini-art/handoff/style_reference_from_hans.png),
    -- so the art can be judged as a whole picture. Only reached from the
    -- pause menu in testing mode ("Test scenes"); not on the area map, no
    -- road out. Always drawn in autumn. Made by tools/scene_layout.py.
    --   a = meadow   d = trail   ~ = the creek   = = a plank bridge (stand-in)
    --   e = rocks    p = a fallen log   M = maple   Y = birch   P = pine
    ["base.scene_woods"] = {
      region = "scene_woods", name = "Test scene: woods", test = true, season = "autumn",
      ring = 10,
      start = { 22, 22 },          -- where Thea stands (col, row), like the picture
      lift = 1.6,
      hills = { { 13, 19, 3, 3 } },  -- the rocky rise the creek tumbles down (no waterfall picture yet)
      -- animals standing still where the picture has them: painted sheet, pose, col, row
      props = {
        { "base.cottontail_painted", "sit_front", 27, 23 },
      },
      ground = {
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaPaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaPaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaYaaaaaMaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaPaPaaadaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaadaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaPaaaaaadaPaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaYaaadaaaPaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaMaaaaaaaadaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaYaaaaadaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaMaaaaaaaaaadapaaaMaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaa~eeaaaaaadaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaP~~~aeeaaadaaaaaYaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaea~~~aaaaddaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaeaaa~~eaddddaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaPa~~adaadddaaaaeaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaa~~daaaaadaaaa~~~aaaaaaaaa",
        "aaaaaaaaaaaaaaaaaYaa=~~aaPaa~~~~~aaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaae~~~~~~~eaaPaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaMaeaaaaeaaaaPaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaeaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaMaaaaaYaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaMaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
      },
    },
    ["base.scene_farm"] = {
      region = "scene_farm", name = "Test scene: farm", test = true, season = "autumn",
      ring = 10,
      start = { 28, 28 },          -- where Thea stands (col, row), like the picture
      -- laid out like ChatGPT's "Watercolor Farmstead" (tools/scene_farm_layout.py)
      props = {
        { "base.well", "still", 32, 37 },
      },
      buildings = {
        [1] = { id = "base.scene_house", art = "farmhouse", name = "Farmhouse", wall = "cream", roof = "fur_grey", trim = "fence_dark",
                closed = "A test farmhouse, laid out like the painting." },
        [2] = { id = "base.scene_greenhouse", art = "greenhouse", name = "Greenhouse", wall = "lake_light", roof = "cream", trim = "fence_dark",
                closed = "A test greenhouse." },
        [3] = { id = "base.scene_shed", art = "boathouse", name = "Open shed", wall = "fence", roof = "fur_grey", trim = "fence_dark",
                closed = "A test shed (the painting's is open at the front)." },
        [8] = { id = "base.scene_coop", art = "barn", name = "Hen house", wall = "barn_red", roof = "barn_dark", trim = "cream",
                closed = "A test hen house." },
      },
      ground = {
        "aaaaaaaaaaaaaaaalllllllllllllllllllllllaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaalllllllllllllllllllllllllaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaalllllllllllllllllllllllllllaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaalllllllllllllllllllllllllllllaaaaaaaaaaaaaa",
        "aaaaaaaaaaaalllllllllllllllllllllllllllllllaaaaaaaaaaaaa",
        "aaaaaaaaaaalllllllllllllllllllllllllllllllllaaaaaaaaaaaa",
        "aaaaaaaaaalllllllllllllllllllllllllllllllllllaaaaaaaaaaa",
        "aaaaaaaaalllllllllllllllllllllllllllllllllllllaaaaaaaaaa",
        "aaaaaaaalllllllllllllllllllllllllllllllllllllllaaaaaaaaa",
        "aaaaaaalllllllllllllllllllllllllllllllllllllllllaaaaaaaa",
        "aaaaaalllllllllllllllllllllllllllllllllllllllllllaaaaaaa",
        "aaaaallllllllllllYlllOllllllllllllllllllllllllllllaaaaaa",
        "aaaalllllllllllllllllllllllllllllllllllllllllllllllaaaaa",
        "aaallllllllllllllllllllllPllllllllllllllllllllllllllaaaa",
        "aallllllllllllllllOllllllllllllllllllllllllllllllllllaaa",
        "allllllllllllllllllllllllllllldlllllllllllllllllllllllaa",
        "llllllllllllllPllllllelllllllldlllllllllllllllllllllllla",
        "lllllllllllllllllllllllllllfffffflllllllllllllllllllllll",
        "lllllllllllllllllllYlllllllfllllflllllllllllllllllllllll",
        "llllllllllllllllllllllPllllf88llfPllllllllllllllllllllll",
        "lllllllllllllMlllllllllllllf88leflllllllllllllllllllllll",
        "lllllllllllllllllllllllllllfllllflllPlllllllllllllllllll",
        "llllllllllllllllllel1111lllfllllflllllllllllllllllllllll",
        "llllllllllllllllllll1111lllfflffflllllllllllllllllllllll",
        "llllllllllllllPlllll1111ddlllldlllllllllllllllllllllllll",
        "llllllllllPlllllll22ldlllddllvvvvvllllllllllllllllllllll",
        "lllllllllllllOllll22ld33lldllvvvvvllllllllllllllllllllll",
        "llllllllllllllllll22ld33llldlvvvvvlelllllMllllllllllllll",
        "lllllllllllllllPel22ldlllllldvvvvvllllllllllllllllllllll",
        "llllllllllllllllllllldlllllvvvvvvvllllll~~llllllllllllll",
        "lllllllllllllllllllllffffffvvvvvvvllll~~~~~lllllllllllll",
        "llllllllllllllllPllllfvvvvvvvvvvvvllll~~~~~lYlllllllllll",
        "lllllllllllllllllllllfvvvvvvvvvvvvllle~~~~~lllllllllllll",
        "lllllllllllllllllllddfvvvvvvvvvvvvllll~~~~~llllllPllllll",
        "llllllllllllllllllllYfvvvvvvvvvvvvlllll~=~llllllllllllll",
        "lllllllllllllllllllllfvvvvvvvvvvvvddddllllllllllllllllll",
        "lllllllllllllllllllllffffffflldlllllllllllllllllllllllll",
        "llllllllllllllllllllllllllllllddllllllllllllllllllllllll",
        "llllllllllllllllllllllllllllllldllllllllllllllllllllllla",
        "alllllllllllllllllllllllllllllldllllelPlllllllllllllllaa",
        "aallllllllllllllllllllllllllllldlllllllllllOlllllllllaaa",
        "aaalllllllllllllllllllllllllllllllllllllllllllllllllaaaa",
        "aaaallllllllllllllllllllllllllPllllllllllllllllllllaaaaa",
        "aaaaalllllllllllllllllllllllllllllllllllllllllllllaaaaaa",
        "aaaaaalllllllllllllllllllllllllllllMlllelllllllllaaaaaaa",
        "aaaaaaalllllllllllllllllllllllMlllllllllllllllllaaaaaaaa",
        "aaaaaaaalllllllllllllllllllllllllllllllllllllllaaaaaaaaa",
        "aaaaaaaaalllllllllllllllllllllllllllelllllllllaaaaaaaaaa",
        "aaaaaaaaaalllllllllllllllllllllllllllllllllllaaaaaaaaaaa",
        "aaaaaaaaaaalllllllllllllllllllllllllllllllllaaaaaaaaaaaa",
        "aaaaaaaaaaaalllllllllllllllllllllllllllllllaaaaaaaaaaaaa",
        "aaaaaaaaaaaaalllllllllllllllllllllllllllllaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaalllllllllllllllllllllllllllaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaalllllllllllllllllllllllllaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaalllllllllllllllllllllllaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaalllllllllllllllllllllaaaaaaaaaaaaaaaaaa",
      },
    },
    -- the second town (Hans, 2026-12-22): old stone and red brick, a crossroads
    -- of craft workshops that went quiet when the bridge came down. The
    -- pictures are Hans's from Gemini (tools/pack_batch10.py); only the inn's is
    -- still borrowed from Bramblewick.
    ["base.cedar_crossing"] = {
      region = "cedar_crossing", name = "Cedar Crossing",
      arrive = "Cedar Crossing. Stone and brick, and somebody's hammer tapping. The highway used to carry on from here.",
      leave = "Back on the highway. Bramblewick is north-west.",
      looks = {
        e = { any = "A block of limestone, half cut. There's a chalk line where the next split will go.",
              winter = "A block of limestone, half cut, with snow along the chalk line." },
      },
      buildings = {
        [1] = { id = "base.feed_store", art = "c_feed_store", name = "Feed store", wall = "barn_red", roof = "fence_dark", trim = "fence_dark",
                closed = "The feed store. Sacks of grain are stacked by the door, but it's shut." },
        [2] = { id = "base.crossing_inn", art = "r_green_inn", art_flip = true, name = "The old inn", wall = "limestone", roof = "barn_dark", trim = "fence_dark",
                closed = "A stone inn, older than anything else here. Its sign creaks: rooms by the night." },
        [3] = { id = "base.crossing_hall", art = "c_township_hall", name = "Township hall", wall = "barn_red", roof = "fur_dark", trim = "fence_dark",
                closed = "The township hall. A faded poster in the window still asks for a new bridge." },
        [4] = { id = "base.crossing_pottery", art = "c_pottery", name = "Pottery", wall = "limestone", roof = "fence_dark", trim = "fence_dark",
                closed = "The pottery. Rows of bowls are drying on a plank, and the kiln shed is still warm." },
        [5] = { id = "base.crossing_glassworks", art = "c_glassworks", name = "Glassworks", wall = "barn_red", roof = "fur_dark", trim = "fence_dark",
                closed = "The glassworks. Something inside glows orange, and the window is full of green bottles." },
        [6] = { id = "base.crossing_mason", art = "c_stonemason", name = "Stonemason's shop", wall = "limestone", roof = "fur_dark", trim = "fence_dark",
                closed = "The stonemason's shop. Tap, tap, tap, stop. Tap, tap. Nobody hears me knock." },
        [7] = { id = "base.crossing_wheelwright", art = "c_wheelwright", name = "Wheelwright and cooper", wall = "barn_red", roof = "fur_dark", trim = "fence_dark",
                closed = "The wheelwright's. Wagon wheels lean by the big doors, next to barrels waiting for their hoops." },
      },
      ground = {
        "aataaaaaaaaaaataataaaaaaaaaaataataaaaaaaaaaa",
        "aaaaaaaaataataaaaaaaaaaataataaaaaaaaaaataata",
        "aaaataataaaaaaaaaaataataaaaaaaaaaataataaaaaa",
        "llllllllllllllllllllllllllllllllllllllllllll",
        "llllllllllllllllllllllllllllllllllllllllllll",
        "llllllllllllllllllllllllllllllllllllllllllll",
        "ll1111111ll222222llllllll3333llll44444llllll",
        "ll1111111ll222222llllllll3333llll44444llllll",
        "ll1111111ll222222ll*lllll3333llll44444llllll",
        "ll1111111ll222222llllllll3333ll*l44444llllll",
        "ll1111111*l222222lllll*ll3333llll44444llllll",
        "ll1111111lllllcllllllllllllclllllllcllll*lll",
        "Gllllcllllllllclsssssssssllclllllllcllllllll",
        "Zcccccccccccccccssssssssscccccccccccccccclll",
        "Zcccccccccccccccssssssssscccccccccccccccclll",
        "Glllllllllllllllssssssssslllllllllllllllllll",
        "llllllllllllllll-sssssss-lllllllllllllllllll",
        "lllllllll*lllllllllcccllllllll*lllllllllllll",
        "lllllllllllllllllllccclllllllllllll*llllllll",
        "llll5555lll6666llllcccll7777llllllllllllllll",
        "llll5555lll6666llllcccll7777lllvvvvvvlllllll",
        "llll5555lll6666lellcccll7777lllvvvvvvlll*lll",
        "llll5555lll6666ll*lcccll7777lllvvvvvvlllllll",
        "llll5555lll6666lellcccll7777llllllllllllllll",
        "llllllclllellclllllcccllllclllllllllllllllll",
        "lllcccccccccccccccccccccccccccccccccccclllll",
        "lllcccccccccccccccccccccccccccccccccccclllll",
        "llllllllllllllllllllllllllllllllllllllllllll",
        "ll*lllllllllll*lllllllllllll*llllllll*llllll",
        "llllllllllllllllllllllllllllllllllllllllllll",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaataaaaaaaataaaaaaaataaaaaaaataaaaaaaataaaa",
      },
    },
  },

  -- buildings on Thea's own farm (digits in src/map.lua FARM)
  farmBuildings = {
    -- inside = the room its door ("D" on the farm map) leads into (src/map.lua BARN, GREENHOUSE)
    [1] = { id = "base.farm_barn", name = "The old barn", art = "r_barn", wall = "barn_red", roof = "fence_dark", trim = "cream",
            inside = "barn",
            -- it starts as a ruin (Hans, 2026-12-08, from the lore): the barn burned
            -- down, but its stone foundation stands strong. Rebuilding it comes later
            -- (a skill: farm.apply "rebuild"); only the rebuilt barn can be walked into.
            ruin = "burnt",
            ruinText = "The barn can wait. I'm not ready to look at it. The stones are still standing, though, strong as ever.",
            closed = "Mum and Dad's old barn. Swallows nest in the rafters; it's empty, waiting for animals." },
    -- the garden shed by the yard (Hans, 2026-12-09): it starts broken,
    -- blocked by fallen boards; clearing them finds Dad's scythe, rake and axe
    -- (data/tools.lua from = "shed"), and then it's an open workshop: a roof on
    -- posts to walk under, with a tool rack and a workbench (Hans, 2026-12-24).
    [3] = { id = "base.garden_shed", name = "The garden shed", structure = "workshop", open = require("data.workshop"), wall = "fence_light", roof = "barn_dark", trim = "fence_dark",
            ruin = "broken",
            ruinText = "Dad's garden shed. Its roof has a hole and fallen boards block the way in. I can see his tools behind them.",
            closed = "My workshop. Dad's tools, right where he kept them." },
    [2] = { id = "base.farm_greenhouse", name = "The greenhouse", art = "greenhouse", wall = "cream", roof = "sky", trim = "fence_dark",
            inside = "greenhouse",
            closed = "Mum's greenhouse. A few panes are cracked, but the beds inside are still good." },
  },

  buildings = {
    [4] = { id = "base.willowbend_house", art = "w_alpine", name = "Willowbend farmhouse", wall = "cream", roof = "fence_dark", trim = "fence",
            closed = "Ida's farmhouse. The flower boxes on the balcony are full. Nobody answers: she must be out in the rows." },
    [5] = { id = "base.willowbend_barn", art = "r_barn", name = "Sheep barn", wall = "barn_red", roof = "fence_dark", trim = "cream",
            closed = "A small red barn. Sheep shuffle and mutter inside." },
    [6] = { id = "base.greystone_house", art = "r_blue_house", name = "Greystone farmhouse", wall = "limestone", roof = "fur_dark", trim = "ink",
            closed = "Gord's farmhouse. The blinds are down. A radio plays somewhere inside." },
    [7] = { id = "base.greystone_shed", art = "t_machine_shed", art_flip = true, name = "Machine shed", wall = "fur_grey", roof = "fur_dark", trim = "ink",
            closed = "A huge steel shed. Combines and sprayers sit inside in the dark, silent." },
  },

  looks = {
    k = "A row of beehives. The bees are busy and don't mind you.",
    J = "A giant tractor, stopped dead since the Rewind. Swallows nest in the cab.",
    U = "A grain bin, tall and silent. The dryer beside it hasn't run in years.",
    L = "A bleached driftwood log, smooth as bone. Good for sitting.",
    r = "Cattails and reeds. Red-winged blackbirds call from the tops.",
    -- the North Woods' wildlife spots. A look can change with the time of
    -- day or the season: "any" is the usual text, and morning (before 10),
    -- evening (from 6 PM), night (after dark) or winter replace it then.
    I = { any = "A den dug in under the roots. Fox tracks lead in and out, and there's a feather by the door.",
          evening = "Two bright eyes watch you from the den, then blink away inside.",
          winter = "A den under the roots. Small, neat fox tracks in the snow, all going in." },
    F = { any = "A beaver lodge of mud and sticks out in the pond. Fresh tooth marks on the saplings by the bank.",
          evening = "A beaver's flat tail slaps the water: whack! Now everyone in the pond knows you're here.",
          winter = "The pond is frozen around the lodge. A little steam rises from the top: someone's home and warm." },
    V = { any = "An old dead pine, full of big oblong holes. A pileated woodpecker has been at work.",
          morning = "Knock-knock-knock... A pileated woodpecker is hammering at the snag, red crest flashing." },
    p = { any = "A mossy log. Lift the edge: a red-backed salamander curls up and stares back. Put it back gently.",
          winter = "A mossy log under the snow. Whatever lives beneath it is asleep till spring." },
    e = { any = "A big limestone boulder, warm in the sun. A garter snake slides off the top as you come close.",
          night = "A big limestone boulder, still a little warm from the day.",
          winter = "A big limestone boulder with a cap of snow." },
  },
}

-- the big places: their ground is drawn from a plan (src/place_plan.lua)
for _, place in pairs(data.places) do
  if place.plan then place.ground = require("src.place_plan").rows(place.plan) end
end

-- thoughts that belong to one place (data/place_looks.lua)
for id, looks in pairs(require("data.place_looks")) do
  local place = data.places[id]
  place.looks = place.looks or {}
  for letter, look in pairs(looks) do place.looks[letter] = place.looks[letter] or look end
end

return data
