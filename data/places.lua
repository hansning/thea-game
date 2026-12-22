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
--   shore   = true: the lake lies beyond its south edge (no woods there)
--   ground  = its map, 30 x 20 tiles (up to 60 wide), one letter a tile:
--     l = yard grass    d = dirt lane     a = wild grass (tall)
--     v = vegetable rows (someone else's: look, don't pick)
--     x = bare, packed field              b = sand        ~ = water
--     r = reeds and cattails              t = a wild tree (cedars and such)
--     k = a beehive     J = a stopped tractor   U = a grain bin
--     L = a driftwood log                 G = a gatepost
--     Z = the road out (back to the area map)
--     c = cobbled street   s = a stone square
--     1 to 9 = buildings: a town's own are in its "buildings"; 4 to 7 (the
--     farms') are in buildings below
-- buildings: the numbered buildings in these places (digits in the map
-- layout; 1 to 3 are the village's, in data/village.lua).
--   wall, roof, trim = palette colour names (data/palette.lua)
-- looks: things Thea can face and look at (A), by their letter on the map.

return {
  places = {
    ["base.willowbend"] = {
      region = "willowbend", name = "Willowbend Farm",
      arrive = "Willowbend Farm. Neat rows, buzzing hives and a hedge full of birds.",
      leave = "Back on the road. The village is east along it.",
      ground = {
        "llllllllllllllllllllllllllllll",
        "ll444444llll55555lllllllllllll",
        "ll444444llll55555llllkllkllkll",
        "ll444444llll55555llllllllllllt",
        "ll444444llll55555lllllllllllll",
        "Gllllddlllllllddllllllllllllll",
        "Zddddddddddddddddddddddddddlll",
        "Zddddddddddddddddddddddddddlll",
        "Gllllllllllldllllllllllllldlll",
        "llvvvvvvvvvldlvvvvvvvvvvvldlll",
        "llvvvvvvvvvldlvvvvvvvvvvvldllt",
        "llvvvvvvvvvldlvvvvvvvvvvvldlll",
        "llvvvvvvvvvldlvvvvvvvvvvvldlll",
        "llvvvvvvvvvldlvvvvvvvvvvvldllt",
        "llvvvvvvvvvldlvvvvvvvvvvvldlll",
        "lllllllllllddddddddddddddlllll",
        "llllllllllllllllllllllllllllll",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "tatatatatatatatatatatatatatata",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
      },
    },
    ["base.greystone"] = {
      region = "greystone", name = "Greystone Acres",
      arrive = "Greystone Acres. Wide, empty fields, and machines that haven't moved in years.",
      leave = "Back on the road. Home is up to the north-west.",
      ground = {
        "llllllllllllllllllllllllllllll",
        "ll666666lll7777777777llUlUllll",
        "ll666666lll7777777777lllllllll",
        "ll666666lll7777777777lllllllll",
        "ll666666lll7777777777lllllllll",
        "Glllldllllllllldllllllllllllll",
        "Zddddddddddddddddddddddddddddl",
        "Zddddddddddddddddddddddddddddl",
        "Gllllllllllllllllllllllllllldl",
        "xxxxxxxxxxxxxxxxxxxxxxxxxxxxdl",
        "xxxxxxxxxxxxxxxxxxxxxxxxxxxxdl",
        "xxxxxxxxxxxJxxxxxxxxxxxxxxxxdl",
        "xxxxxxxxxxxxxxxxxxxxxxxxxxxxdl",
        "xxxxxxxxxaaxxxxxxxxxxxxxxxxxdl",
        "xxxxxxxxaaaaxxxxxxxxxJxxxxxxdl",
        "xxxaaxxxxaaxxxxxxxxxxxxxaaxxdl",
        "xxaaaaxxxxxxxxxxxxxxxxxaaaaxdl",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
      },
    },
    ["base.heron_marsh"] = {
      region = "marsh", name = "Heron Marsh",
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
      region = "sandbar", name = "Sandbar Point", shore = true,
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
      region = "cedar_hollow", name = "Cedar Hollow",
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
      leave = "Back on the highway. Home is south-east.",
      ground = {
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "bbbbbbbbbb~~~~~~~~bbbbbbbbbbbb",
        "bbbbbbbbbbbbLbbbbbbbbbbbLbbbbb",
        "llll333333llllllllllllllllllll",
        "llll333333lll111111ll2222222ll",
        "GlllllllllllL111111ll2222222ll",
        "Zcccccccccccc111111ll2222222ll",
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
        [1] = { id = "base.harbour_store", art = "g_fish_shed", name = "Bait and tackle", wall = "lake_light", roof = "lake_dark", trim = "cream",
                closed = "Bait and tackle. A hand-written sign: \"Gone fishing.\"" },
        [2] = { id = "base.harbour_chapel", art = "t_chapel", name = "Harbour chapel", wall = "cream", roof = "fur_dark", trim = "fence_dark",
                closed = "A white chapel by the water. The door is locked, but the bell rope sways." },
        [3] = { id = "base.boathouse", art = "boathouse", name = "Boathouse", wall = "fence", roof = "barn_dark", trim = "cream",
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
      region = "north_woods", name = "North Woods",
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
      ground = {
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "atataaaaaaataaaaaaaataaaaataaa",
        "ll1111lll2222222lll3333lllllll",
        "ll1111lll2222222lll3333lllllll",
        "ll1111lll2222222lll3333lllllll",
        "ll1111lll2222222lll3333lllllll",
        "ll1111lll2222222lll3333lllllll",
        "ll1111lll2222222llllllllllllll",
        "llldllllllldllllllldllllllllll",
        "Gllddddddddddddddddddlllllllll",
        "Zddddddddddddddddddddddddddlll",
        "Zddddddddddddddddddddddddddlll",
        "Glllllllllllllllllllllllllllll",
        "llllllllllllflllllllllllllllll",
        "llllllllllllflllllllllllllllll",
        "llllltllllllflllllllllllltllll",
        "llllllllllllflllllllllllllllll",
        "llllllllllllflllllllllllllllll",
        "llllllllllllflllllllllllllllll",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
      },
      shore = true,
      buildings = {
        [1] = { id = "base.saltwind_house", art = "bakery_cottage", name = "Saltwind cottage", wall = "cream", roof = "lake_dark", trim = "fence_dark",
                closed = "A low stone cottage. A shepherd's crook leans by the door. Nobody's in: Kesta must be up with the flock." },
        [2] = { id = "base.saltwind_barn", art = "barn", name = "Wool barn", wall = "barn_red", roof = "fence_dark", trim = "cream",
                closed = "The wool barn. Fleeces hang drying from the rafters, soft and smelling of lanolin." },
        [3] = { id = "base.saltwind_shed", art = "boathouse", name = "Lambing shed", wall = "fence", roof = "barn_dark", trim = "cream",
                closed = "A snug lambing shed, deep in clean straw. Empty for now." },
      },
    },
    ["base.applewood"] = {
      region = "applewood", name = "Applewood Orchard",
      arrive = "Applewood Orchard. Row after row of old apple trees, and the creak of a cider press somewhere.",
      leave = "Back on the lane. Bramblewick is just south.",
      ground = {
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "lllll1111111llll2222llllllllll",
        "lllll1111111llll2222llllllllll",
        "lllll1111111llll2222llllllllll",
        "lllll1111111llll2222lllllkklkl",
        "lllll1111111llll2222lllllkklkl",
        "llllllllllllllll2222llllllllll",
        "lllllllldlllllllldllllllllllll",
        "Gllllllldddddddddddlllllllllll",
        "Zddddddddddddddddddddddddddlll",
        "Zddddddddddddddddddddddddddlll",
        "Glllllllllllllldlllllllllllllt",
        "ltltltltltltllldlltltltltltltl",
        "llllllllllllllldllllllllllllll",
        "ltltltltltltllldlltltltltltltl",
        "llllllllllllllldllllllllllllll",
        "ltltltltltltllldlltltltltltltl",
        "llllllllllllllldllllllllllllll",
        "ltltltltltltllldlltltltltltltl",
        "llllllllllllllldllllllllllllll",
        "llllllllllllllldlllllllll3333l",
        "ltltltltltltllldlltltltll3333l",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "tatatatatatatatatatatatatatata",
      },
      buildings = {
        [1] = { id = "base.applewood_house", art = "farmhouse", name = "Orchard house", wall = "cream", roof = "barn_dark", trim = "fence_dark",
                closed = "The orchard house. Baskets are stacked on the porch, waiting for autumn." },
        [2] = { id = "base.applewood_press", art = "bakery_cottage", art_flip = true, name = "Cider house", wall = "limestone", roof = "fence_dark", trim = "cream",
                closed = "The cider house. A big wooden press stands inside, its screw turned by hand. It smells sweet and sharp." },
        [3] = { id = "base.applewood_cellar", art = "t_cellar", name = "Apple cellar", wall = "fur_grey", roof = "grass_dark", trim = "limestone",
                closed = "A root cellar dug into the bank, its roof grown over with grass. Cold air breathes out of the door." },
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
    ["base.cedar_crossing"] = {
      region = "cedar_crossing", name = "Cedar Crossing",
      arrive = "Cedar Crossing, where the highway stops at the broken bridge.",
      leave = "Back on the highway. Bramblewick is north-west.",
      ground = {
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "aataaaaaaataaaaaaaataaaaataaaa",
        "llllllllllllllllllllllllllllll",
        "ll1111111llll2222222lll333333l",
        "ll1111111llll2222222lll333333l",
        "ll1111111llll2222222lll333333l",
        "Glllclllllllllllcllllllllcllll",
        "Zccccccccccccccccccccccccccccc",
        "Zccccccccccccccccccccccccccccc",
        "Gllllllllllllllcclllllllllllll",
        "lllllllllllllllcclllllllllllll",
        "lllllllllllllsssssllllllllllll",
        "lllllllllllllsssssllllllllllll",
        "llllllllllllllllllllllllllllll",
        "llllllllllllllllllllllllllllll",
        "fffffffffffffllllfffffffffffff",
        "fffffffffffffllllfffffffffffff",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        "tatatatatatatatatatatatatatata",
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
      },
      buildings = {
        [1] = { id = "base.feed_store", art = "barn", name = "Feed store", wall = "barn_red", roof = "fence_dark", trim = "cream",
                closed = "The feed store. Sacks of grain are stacked by the door, but it's shut." },
        [2] = { id = "base.crossing_inn", art = "general_store", art_flip = true, name = "The old inn", wall = "limestone", roof = "barn_dark", trim = "fence_dark",
                closed = "A stone inn, older than anything else here. Its sign creaks: rooms by the night." },
        [3] = { id = "base.crossing_hall", art = "farmhouse", art_flip = true, name = "Township hall", wall = "sand_light", roof = "leaf_dark", trim = "fence_dark",
                closed = "The township hall. The notice in the window is about the ferry schedule." },
      },
    },
  },

  -- buildings on Thea's own farm (digits in src/map.lua FARM)
  farmBuildings = {
    -- inside = the room its door ("D" on the farm map) leads into (src/map.lua BARN, GREENHOUSE)
    [1] = { id = "base.farm_barn", name = "The old barn", art = "barn", wall = "barn_red", roof = "fence_dark", trim = "cream",
            inside = "barn",
            -- it starts as a ruin (Hans, 2026-12-08, from the lore): the barn burned
            -- down, but its stone foundation stands strong. Rebuilding it comes later
            -- (a skill: farm.apply "rebuild"); only the rebuilt barn can be walked into.
            ruin = "burnt",
            ruinText = "The barn burned down years ago. Only the stone foundation still stands, strong as ever. Dad always talked about rebuilding it... maybe one day I will.",
            closed = "Mum and Dad's old barn. Swallows nest in the rafters; it's empty, waiting for animals." },
    -- the garden shed by the yard (Hans, 2026-12-09): it starts broken, its
    -- door blocked by fallen boards; clearing them finds Dad's scythe, rake and
    -- axe (data/tools.lua from = "shed"), and then it's Thea's tool shed.
    [3] = { id = "base.garden_shed", name = "The garden shed", structure = "garden_shed", wall = "fence_light", roof = "barn_dark", trim = "fence_dark",
            ruin = "broken", toolShed = true,
            ruinText = "The garden shed. Its roof sags and fallen boards block the door. I bet Dad's tools are still inside.",
            closed = "My tool shed. Dad's tools, right where he kept them." },
    [2] = { id = "base.farm_greenhouse", name = "The greenhouse", art = "greenhouse", wall = "cream", roof = "sky", trim = "fence_dark",
            inside = "greenhouse",
            closed = "Mum's greenhouse. A few panes are cracked, but the beds inside are still good." },
  },

  buildings = {
    [4] = { id = "base.willowbend_house", art = "farmhouse", art_flip = true, name = "Willowbend farmhouse", wall = "cream", roof = "leaf_dark", trim = "fence_dark",
            closed = "Ida's farmhouse. Nobody answers: she must be out in the rows." },
    [5] = { id = "base.willowbend_barn", art = "barn", name = "Sheep barn", wall = "barn_red", roof = "fence_dark", trim = "cream",
            closed = "A small red barn. Sheep shuffle and mutter inside." },
    [6] = { id = "base.greystone_house", art = "general_store", name = "Greystone farmhouse", wall = "limestone", roof = "fur_dark", trim = "ink",
            closed = "Gord's farmhouse. The blinds are down. A radio plays somewhere inside." },
    [7] = { id = "base.greystone_shed", art = "t_machine_shed", art_flip = true, name = "Machine shed", wall = "fur_grey", roof = "fur_dark", trim = "ink",
            closed = "A huge steel shed. Combines and sprayers sit inside in the dark, silent." },
  },

  looks = {
    k = "A row of beehives. The bees are busy and don't mind you.",
    J = "A giant tractor, stopped dead since EDEN came. Swallows nest in the cab.",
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
