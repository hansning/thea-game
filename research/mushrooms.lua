-- research/mushrooms.lua: real-world facts about mushrooms around a Prince Edward
-- County farm, gathered by Claude (2026-12-06). Not loaded by the game.
-- See docs/DATA_GUIDE.md.
--
-- SAFETY: the game must never teach that a real
-- wild mushroom is safe to eat from a picture. Deadly ones (destroying angel,
-- false morel) look like good ones. In the game, Thea only eats a mushroom after
-- a villager who knows them checks it, and the journal says so (proposed:
-- Hans to confirm).
--
-- Fields: edible ("edible", "poisonous", "deadly", "inedible" or "medicinal"),
-- seasons, grows (where and on what), sizeCm (cap or body across), lookalike (the
-- ID of the dangerous or edible twin, if any), looks (for ChatGPT), sources.

return {
  ["base.morel"] = {
    status = "draft",                -- County dates and host trees are typical figures (the source gives Ohio's late March to mid-May),
    name = "Morel", latin = "Morchella sp.",
    edible = "edible",
    seasons = "Spring: about late April to May in the County.",
    grows = "Ground in woods and old orchards, near dying elms, ash and apple trees.",
    sizeCm = { 5, 12 },
    lookalike = "base.false_morel",
    looks = "Honeycomb cap of pits and ridges, hollow inside from top to bottom.",
    sources = { "Ohio State University Extension, Wild mushrooms fact sheet (Ohio seasons, close to the County's): https://cfaes.osu.edu/fact-sheet/wild-mushrooms" },
  },

  ["base.false_morel"] = {
    status = "draft",                -- size and habitat are typical figures,
    name = "False morel", latin = "Gyromitra esculenta",
    edible = "deadly",
    seasons = "Spring, with the morels.",
    grows = "Ground under conifers.",
    sizeCm = { 5, 10 },
    lookalike = "base.morel",
    looks = "Brain-like wrinkled reddish-brown cap (not pitted), cottony inside, not hollow.",
    sources = { "Ohio State University Extension, Wild mushrooms fact sheet (Ohio seasons, close to the County's): https://cfaes.osu.edu/fact-sheet/wild-mushrooms" },
  },

  ["base.chanterelle"] = {
    status = "draft",                -- size and smell are typical figures,
    name = "Golden chanterelle", latin = "Cantharellus sp.",
    edible = "edible",
    seasons = "June to September.",
    grows = "Ground under hardwoods, especially oak, and hemlock.",
    sizeCm = { 3, 10 },
    lookalike = "base.jack_o_lantern",
    looks = "Golden-yellow vase shape with blunt false gills running down the stem; smells of apricots.",
    sources = { "Ohio State University Extension, Wild mushrooms fact sheet (Ohio seasons, close to the County's): https://cfaes.osu.edu/fact-sheet/wild-mushrooms" },
  },

  ["base.jack_o_lantern"] = {
    status = "draft",                -- season, size and glow are typical figures,
    name = "Jack-o'-lantern", latin = "Omphalotus illudens",
    edible = "poisonous",
    seasons = "Late summer and autumn.",
    grows = "In clusters at stump bases and buried roots.",
    sizeCm = { 5, 20 },
    lookalike = "base.chanterelle",
    looks = "Bright orange clusters with true sharp gills; the gills can glow faintly in the dark.",
    sources = { "Ohio State University Extension, Wild mushrooms fact sheet (Ohio seasons, close to the County's): https://cfaes.osu.edu/fact-sheet/wild-mushrooms" },
  },

  ["base.chicken_of_the_woods"] = {
    status = "draft",                -- size and host are typical figures,
    name = "Chicken of the woods", latin = "Laetiporus sulphureus",
    edible = "edible",
    seasons = "Summer and autumn.",
    grows = "Shelves on living or dead oak and other hardwoods.",
    sizeCm = { 10, 40 },
    lookalike = nil,
    looks = "Stacked orange shelves with sulphur-yellow edges and no gills.",
    sources = { "Ohio State University Extension, Wild mushrooms fact sheet (Ohio seasons, close to the County's): https://cfaes.osu.edu/fact-sheet/wild-mushrooms" },
  },

  ["base.hen_of_the_woods"] = {
    status = "draft",                -- no source fetched: typical figures,
    name = "Hen of the woods", latin = "Grifola frondosa",
    edible = "edible",
    seasons = "Autumn.",
    grows = "Base of old oaks, the same tree year after year.",
    sizeCm = { 20, 60 },
    lookalike = nil,
    looks = "Big grey-brown rosette of overlapping frilly caps, like a sitting hen.",
    sources = { "TODO: find an Ontario source" },
  },

  ["base.oyster"] = {
    status = "draft",                -- no source fetched: typical figures,
    name = "Oyster mushroom", latin = "Pleurotus ostreatus",
    edible = "edible",
    seasons = "Cool spells, spring to late autumn, even mild winter days.",
    grows = "Shelves on dead poplar, maple and beech logs.",
    sizeCm = { 5, 20 },
    lookalike = nil,
    looks = "Pale grey to cream fan-shaped shelves with gills running down to a short side stem.",
    sources = { "TODO: find an Ontario source" },
  },

  ["base.giant_puffball"] = {
    status = "checked",
    name = "Giant puffball", latin = "Calvatia gigantea",
    edible = "edible",
    seasons = "Late August to early October.",
    grows = "Meadows, pastures, open woods and lawns.",
    sizeCm = { 20, 60 },
    lookalike = nil,
    looks = "White ball like a football or a lost soccer ball; solid white inside when young, then a puff of brown spores.",
    sources = { "Ohio State University Extension, Wild mushrooms fact sheet (Ohio seasons, close to the County's): https://cfaes.osu.edu/fact-sheet/wild-mushrooms" },
  },

  ["base.shaggy_mane"] = {
    status = "draft",                -- size is a typical figure,
    name = "Shaggy mane", latin = "Coprinus comatus",
    edible = "edible",
    seasons = "Late summer to autumn.",
    grows = "Grassy areas and hard-packed ground, roadsides.",
    sizeCm = { 5, 15 },
    lookalike = nil,
    looks = "Tall white shaggy cylinder; the gills melt into black ink within hours.",
    sources = { "Ohio State University Extension, Wild mushrooms fact sheet (Ohio seasons, close to the County's): https://cfaes.osu.edu/fact-sheet/wild-mushrooms" },
  },

  ["base.lions_mane"] = {
    status = "draft",                -- no source fetched: typical figures,
    name = "Lion's mane", latin = "Hericium erinaceus",
    edible = "edible",
    seasons = "Late summer and autumn.",
    grows = "Wounds on old beech, maple and oak.",
    sizeCm = { 10, 30 },
    lookalike = nil,
    looks = "White ball of long hanging icicle-like spines; no cap.",
    sources = { "TODO: find an Ontario source" },
  },

  ["base.wine_cap"] = {
    status = "draft",                -- no source fetched: typical figures,
    name = "Wine cap", latin = "Stropharia rugosoannulata",
    edible = "edible",
    seasons = "Late spring to autumn.",
    grows = "Wood-chip mulch and straw beds; easy to grow in the garden (a farm crop idea).",
    sizeCm = { 5, 15 },
    lookalike = nil,
    looks = "Wine-red cap fading to tan, thick white stem with a ring.",
    sources = { "TODO: find an Ontario source" },
  },

  ["base.shiitake"] = {
    status = "draft",                -- not wild in Ontario; all typical figures,
    name = "Shiitake", latin = "Lentinula edodes",
    edible = "edible",
    seasons = "Grown on logs; spring to autumn after soaking.",
    grows = "Not wild here: grown on oak or maple logs plugged with spawn (a farm crop idea).",
    sizeCm = { 5, 10 },
    lookalike = nil,
    looks = "Brown cap with white flecks at the edge, white gills.",
    sources = { "TODO: find an Ontario source" },
  },

  ["base.destroying_angel"] = {
    status = "draft",                -- size and look are typical figures,
    name = "Destroying angel", latin = "Amanita bisporigera",
    edible = "deadly",
    seasons = "July to October.",
    grows = "Mixed woods, on the ground.",
    sizeCm = { 5, 12 },
    lookalike = nil,
    looks = "Pure white cap, gills, stem and ring, with a cup at the base hidden in the soil.",
    sources = { "Ohio State University Extension, Wild mushrooms fact sheet (Ohio seasons, close to the County's): https://cfaes.osu.edu/fact-sheet/wild-mushrooms" },
  },

  ["base.fly_agaric"] = {
    status = "draft",                -- season, colour and hosts are typical figures,
    name = "Fly agaric", latin = "Amanita muscaria",
    edible = "poisonous",
    seasons = "Late summer and autumn.",
    grows = "Under trees, especially birch and pine.",
    sizeCm = { 8, 20 },
    lookalike = nil,
    looks = "Yellow-orange cap (red in Europe) with white warts; the storybook toadstool.",
    sources = { "Ohio State University Extension, Wild mushrooms fact sheet (Ohio seasons, close to the County's): https://cfaes.osu.edu/fact-sheet/wild-mushrooms" },
  },

  ["base.turkey_tail"] = {
    status = "draft",                -- no source fetched: typical figures,
    name = "Turkey tail", latin = "Trametes versicolor",
    edible = "inedible",
    seasons = "All year on dead wood.",
    grows = "Dead hardwood logs and stumps.",
    sizeCm = { 2, 8 },
    lookalike = nil,
    looks = "Thin leathery fans striped in brown, grey and blue rings, like a turkey's tail.",
    sources = { "TODO: find an Ontario source" },
  },

  ["base.artists_conk"] = {
    status = "draft",                -- no source fetched: typical figures,
    name = "Artist's conk", latin = "Ganoderma applanatum",
    edible = "inedible",
    seasons = "All year; grows a new layer each year.",
    grows = "Big hard shelves on dead or dying hardwoods.",
    sizeCm = { 10, 50 },
    lookalike = nil,
    looks = "Hard brown shelf with a white underside that browns where you scratch it, so you can draw on it.",
    sources = { "TODO: find an Ontario source" },
  },

  ["base.chaga"] = {
    status = "draft",                -- no source fetched: typical figures,
    name = "Chaga", latin = "Inonotus obliquus",
    edible = "medicinal",
    seasons = "All year.",
    grows = "Black lumps on living birch.",
    sizeCm = { 10, 40 },
    lookalike = nil,
    looks = "Black cracked lump like burnt charcoal on a birch trunk, rusty orange inside.",
    sources = { "TODO: find an Ontario source" },
  },

}
