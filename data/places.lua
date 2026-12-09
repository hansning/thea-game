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
        [1] = { id = "base.harbour_store", art = "bakery_cottage", art_flip = true, name = "Bait and tackle", wall = "lake_light", roof = "lake_dark", trim = "cream",
                closed = "Bait and tackle. A hand-written sign: \"Gone fishing.\"" },
        [2] = { id = "base.harbour_chapel", name = "Harbour chapel", wall = "cream", roof = "fur_dark", trim = "fence_dark",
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
      sign = { 3, 16 },  -- a signpost by the road out: { col, row }, rows counted from its top
      ring = 13,         -- woods drawn 13 tiles deep around it (8 elsewhere), so the view never runs out
      lift = 1.6,        -- hills drawn 1.6x taller than the farm's (the rules don't change)
      hills = {
        { 29, 6, 5, 6 },  { 25, 8, 4, 2.5 },   -- the lookout, and the shoulder the trail climbs
        { 7, 5, 7.5, 4 }, { 16, 3, 5, 3 }, { 21, 3, 3.5, 2.5 }, { 37, 6, 5.5, 3.5 },   -- the north ridge
        { 7, 26, 5, 3 },  { 31, 23, 6, 2.5 }, { 26, 28, 5, 2 }, { 12, 18, 4, 1.5 },    -- low rises in the south
      },
      ground = {
        "tttttttttttttttttttttttttttttttttttttttt",
        "ttt,,tt,,t,tt,tttttt,,,,t,ttt,tt,tt,,ttt",
        "ttt,t,ttt,tttt,t,tt,,t,,t,,,,t,,,t,,,,tt",
        "t,tt,tt,t,,,,,,,t,,,,tt,,,aaa,,t,,,,,ttt",
        "ttt,,,,,,tt,,t,,,t,,t,,,,aaaea,t,,,,,ttt",
        "ttt,,t,,,t,,,,,,,,,t,,,,aaadaaa,,,,t,ttt",
        "tt,,t,,,t,,t,t,tt,,,t,,,,edaaa,,,,,t,,tt",
        "ttt,rt,Vt,,,,,,t,,,t,,,,,daaa,,t,,,t,ttt",
        "t,,~~~,,t,,,,,t,,,,,,t,,d,,t,,,,t,,,,ttt",
        "tt,~~~,,,,,t,,t,t,,,,,,dd,,t,,,,,,,t,ttt",
        "ttr~~~~,,,,rrr,,,,,,,,dd,,,,,,,t,,,,,t,t",
        "ttt,,~~~,~~~~~,rt,,t,,d,,,,,,,,,,,,t,t,t",
        "tt,,,,~~~~~r~p~~,,t,,dd,,,,,,,,,,,,,tttt",
        "tt,,,,,tr,,,,r~~~~~rdd,rt,,,r,rt,,t,,ttt",
        "tt,t,t,,,,,t,,,rr~~+++~~rr~~~~~,,,t,,,tt",
        "G,,,,,,,,,,,,,,,t,,d,,~~~~~~rr~~,t,,,ttt",
        "Zdddddddddddddddddd,,,t,r,,,tr~~~,tt,ttt",
        "Zdddddddddddddddddd,,,,,,,,,,,e,~~~~tttt",
        "G,,,,,,,,,,,,,,,,d,,,,,,,,t,,,,r~~~~~rtt",
        "t,,,,,,,,,,a,,,,dd,,t,,,,,,,,,t,~~F~~rtt",
        "t,,,,,,,,Iaaaa,,d,,,t,,,,,t,t,t,~~~~~rtt",
        "tt,tt,,,aaaaaaa,d,,t,,,,t,,,,,,,,~~~rttt",
        "t,t,,,,taaaaaaa,dd,,,t,,,,,,,aaaarr,,ttt",
        "tt,t,t,taaaaaadd,d,,,,,,,,,,,aaaap,t,,,t",
        "ttt,,,,,taaaaa,,dd,,,t,,,,,,aaaaaaa,,,,t",
        "t,,,,,e,,,,a,,t,,dd,,,,t,,,,,aaaaat,,,tt",
        "t,,,,,,,,t,,,,,,,,d,,,,,,,,t,aaaaa,,t,tt",
        "t,,t,,,,t,,,,t,,,ddd,,,,,,,,,,,,,,,t,ttt",
        "tt,,,,,,,,,t,,,,,ddd,,,,,,,,,,,,,,t,,t,t",
        "t,t,,,t,,,,t,,,t,,,,,,,,t,,,,,t,,,,t,,tt",
        "t,,,t,,,,t,,,,,tt,ttt,tttttttttttttt,ttt",
        "t,,,,,,,,ttttttttttttttttttttttttttttttt",
      },
    },
    ["base.cedar_crossing"] = {
      region = "cedar_crossing", name = "Cedar Crossing",
      arrive = "Cedar Crossing, where the highway meets the road to the mainland.",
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
            ruinText = "The barn burned down years ago. Only the stone foundation still stands, strong as ever. It could be rebuilt one day.",
            closed = "Your parents' old barn. Swallows nest in the rafters; it's empty, waiting for animals." },
    -- the garden shed by the yard (Hans, 2026-12-09): it starts broken, its
    -- door blocked by fallen boards; clearing them finds Dad's scythe, rake and
    -- axe (data/tools.lua from = "shed"), and then it's Thea's tool shed.
    [3] = { id = "base.garden_shed", name = "The garden shed", wall = "fence_light", roof = "barn_dark", trim = "fence_dark",
            ruin = "broken", toolShed = true,
            ruinText = "The garden shed. Its roof sags and fallen boards block the door. Dad's tools might still be inside.",
            closed = "Your tool shed." },
    [2] = { id = "base.farm_greenhouse", name = "The greenhouse", art = "greenhouse", wall = "cream", roof = "sky", trim = "fence_dark",
            inside = "greenhouse",
            closed = "Your parents' greenhouse. A few panes are cracked, but the beds inside are still good." },
  },

  buildings = {
    [4] = { id = "base.willowbend_house", art = "farmhouse", art_flip = true, name = "Willowbend farmhouse", wall = "cream", roof = "leaf_dark", trim = "fence_dark",
            closed = "Ida's farmhouse. Nobody answers: she must be out in the rows." },
    [5] = { id = "base.willowbend_barn", art = "barn", name = "Sheep barn", wall = "barn_red", roof = "fence_dark", trim = "cream",
            closed = "A small red barn. Sheep shuffle and mutter inside." },
    [6] = { id = "base.greystone_house", art = "general_store", name = "Greystone farmhouse", wall = "limestone", roof = "fur_dark", trim = "ink",
            closed = "Gord's farmhouse. The blinds are down. A radio plays somewhere inside." },
    [7] = { id = "base.greystone_shed", art = "barn", art_flip = true, name = "Machine shed", wall = "fur_grey", roof = "fur_dark", trim = "ink",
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
