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
--   ground  = its map, 30 x 20 tiles, one letter a tile:
--     l = yard grass    d = dirt lane     a = wild grass (tall)
--     v = vegetable rows (someone else's: look, don't pick)
--     x = bare, packed field              b = sand        ~ = water
--     r = reeds and cattails              t = a wild tree (cedars and such)
--     k = a beehive     J = a stopped tractor   U = a grain bin
--     L = a driftwood log                 G = a gatepost
--     Z = the road out (back to the area map)
--     4 to 9 = buildings (see buildings below)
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
  },

  buildings = {
    [4] = { id = "base.willowbend_house", name = "Willowbend farmhouse", wall = "cream", roof = "leaf_dark", trim = "fence_dark",
            closed = "Ida's farmhouse. Nobody answers: she must be out in the rows." },
    [5] = { id = "base.willowbend_barn", name = "Sheep barn", wall = "barn_red", roof = "fence_dark", trim = "cream",
            closed = "A small red barn. Sheep shuffle and mutter inside." },
    [6] = { id = "base.greystone_house", name = "Greystone farmhouse", wall = "limestone", roof = "fur_dark", trim = "ink",
            closed = "Gord's farmhouse. The blinds are down. A radio plays somewhere inside." },
    [7] = { id = "base.greystone_shed", name = "Machine shed", wall = "fur_grey", roof = "fur_dark", trim = "ink",
            closed = "A huge steel shed. Combines and sprayers sit inside in the dark, silent." },
  },

  looks = {
    k = "A row of beehives. The bees are busy and don't mind you.",
    J = "A giant tractor, stopped dead since EDEN came. Swallows nest in the cab.",
    U = "A grain bin, tall and silent. The dryer beside it hasn't run in years.",
    L = "A bleached driftwood log, smooth as bone. Good for sitting.",
    r = "Cattails and reeds. Red-winged blackbirds call from the tops.",
  },
}
