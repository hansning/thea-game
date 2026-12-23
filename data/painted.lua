-- data/painted.lua: the painted sprites (docs/ART_GUIDE.md section 10), and
-- how each one is cut into frames and animated.
--
-- A painted sheet is a PNG in assets/sprites/painted/, made at 2x the game's
-- size by tools/pack_painted.py. Frames sit in a grid, edge to edge.
-- Until "on" is true, the game ignores all of this and keeps the old pictures.
-- A sheet whose file isn't there yet is skipped, so entries can be written
-- before the art arrives.
--
-- Each sheet (by a stable ID):
--   file   = the PNG's name in assets/sprites/painted/
--   frame  = { width, height } of one frame, in art pixels
--   anchor = { x, y } inside a frame: the point that stands on the ground
--            (bottom centre, 2 px above the bottom edge, unless the guide
--            in docs/sprites/painted_<name>.md says otherwise)
--   poses  = what it can do. Each pose:
--     row    = which row of the sheet (from 1)
--     frames = which frames of that row, in order (from 1). One frame = still.
--     fps    = poses a second (chunky and slow: 1 for a quiet stream, about
--              2 for a walk). Each pose has its own, set here, not in code.
-- The game never blends between frames; things still glide smoothly across
-- the ground while their frames step.

-- Crops: one row per crop, in the order of data/crops.lua (crop.row), and
-- three growth pictures each: sprout, growing, ready. The poses are named
-- "<crop ID>/<picture>", e.g. "base.carrot/3". src/farm.lua drawCrop picks
-- the picture from the crop's stage.
local cropPoses = {}
for id, crop in pairs(require("data.crops")) do
  for picture = 1, crop.flower and 0 or 3 do   -- (flowers name their own pictures)
    cropPoses[id .. "/" .. picture] = { row = crop.row, frames = { picture } }
  end
end

local painted = {
  -- On since 2026-12-08 (Gemini's crop pictures). Sheets whose files aren't
  -- here yet are skipped, so everything else keeps its old picture.
  on = true,

  -- Painted art is twice the game's size, drawn at half size in world units.
  -- The world canvas is 800x800 (2 pixels per world unit), so every painted
  -- pixel still shows.
  scale = 0.5,

  -- The swaying tall-grass tufts (world_draw addGrassTufts) slowed the game
  -- down. Hans (2026-12-08): switch them off for now; the painted ground
  -- shows tall grass on its own. true = tufts back.
  grassTufts = false,

  -- One painting across many tiles (Hans, 2026-12-09: the ground looked "very
  -- tile like"). Ground cell number (world_draw ISO_TILE) -> a picture in
  -- ground_world/ that repeats every "tiles" tiles each way; each tile shows
  -- only its own slice of it, picked by where it is, so a field reads as one
  -- painting. Made by tools/make_painted_ground.py (WORLD; keep them matching).
  -- Cells not listed keep their own soft-edged pictures.
  groundWorld = {
    [22] = { file = "short_grass", tiles = 4 }, [23] = { file = "short_grass", tiles = 4 },
    [24] = { file = "short_grass", tiles = 4 },
    [27] = { file = "mowed", tiles = 4 },
    [30] = { file = "meadow", tiles = 4 }, [31] = { file = "meadow", tiles = 4 },
    [35] = { file = "forest_floor", tiles = 4 }, [29] = { file = "forest_floor", tiles = 4 },
    [0] = { file = "dirt_path", tiles = 2 },
    [18] = { file = "dry_field", tiles = 4 },
    [11] = { file = "packed_soil", tiles = 2 },
    [17] = { file = "loose_soil", tiles = 2 },
    [25] = { file = "raked_bed", tiles = 2 },
    [61] = { file = "cobbles", tiles = 2 },
    [63] = { file = "slabs", tiles = 2 },
    -- the farmhouse's floors (tools/build_farmhouse_rooms.py)
    [102] = { file = "house_boards", tiles = 2 }, [103] = { file = "house_lino", tiles = 2 },
    -- the area map's mountains (tools/make_mountain_ground.py)
    [100] = { file = "rock", tiles = 4 }, [101] = { file = "peak", tiles = 4 },
    -- the flat limestone of the rocky shore (the same tool)
    [104] = { file = "limestone", tiles = 4 },
    [105] = { file = "sand", tiles = 4 },          -- beaches and dunes (the same tool)
    -- tall wild grass (Claude's code-painted grass, already in the game's view)
    [33] = { file = "tall_grass", tiles = 2 }, [34] = { file = "tall_grass", tiles = 2 },
    [38] = { file = "tall_grass", tiles = 2 }, [39] = { file = "tall_grass", tiles = 2 },
  },
  -- A soft watercolour wash over the whole ground (ochre and sage glaze
  -- pools, multiplied over it), so neighbouring tiles of the same ground still differ.
  -- washTiles = how many tiles across one repeat of it covers.
  groundWash = { file = "ground_wash.png", washTiles = 16 },
  -- One span of Gemini's rail fence (post, rails, post), running up and to the
  -- right like the tile grid, made by tools/pack_fence.py. base = where its
  -- upper-right post stands in the picture; the lower-left post is one tile away.
  -- One shared picture (2026-12-11): sheets that are drawn mixed together
  -- (trees, shrubs, crops, fences, yard things) are copied side by side into
  -- one 2048 x 1024 picture when the game starts. The graphics chip can then draw a tree, a
  -- shrub and a fence one after another in a single batch, instead of a new
  -- batch each time the picture changes (iPhone: 99 batches, 17 fps south of
  -- the greenhouse). x, y = where each sheet's top-left corner goes; spare =
  -- the room left over (the fence pictures go there when they fit).
  shared = {
    w = 2048, h = 1024,
    sheets = {
      { "base.trees_summer", 0, 0 },      -- 336 x 1008
      { "base.trees_autumn", 336, 0 },    -- 336 x 756
      { "base.trees_winter", 336, 756 },  -- 336 x 252
      { "base.shrubs", 672, 0 },          -- 192 x 576
      { "base.wildflowers", 864, 0 },     -- 144 x 48
      { "base.scenery", 672, 976 },       -- 288 x 48 (reeds and cattails)
      { "base.willow", 864, 48 },         -- 160 x 400 (the black willow)
      { "base.white_pine", 864, 576 },    -- 160 x 400
      -- the right half (2026-12-22)
      { "base.outdoor", 1024, 0 },        -- 896 x 384 (yard things and junk)
      { "base.crops", 1024, 384 },        -- 144 x 624
      { "base.house_rooms", 1168, 384 },  -- 768 x 256 (the farmhouse's walls)
      { "base.well", 1936, 384 },         -- 64 x 96
      { "base.scarecrow", 1936, 480 },    -- 96 x 112
      { "base.boulder", 1936, 592 },      -- 96 x 80
      { "base.hens", 1312, 832 },         -- 192 x 144
      { "base.young_flowers", 1504, 832 }, -- 288 x 48
      { "base.coop", 1504, 880 },         -- 192 x 96
      { "base.winter_meadow", 1504, 976 }, -- 384 x 48
      { "base.small_things", 1312, 976 }, -- 192 x 32
      { "garden.marks", 1168, 832 },      -- 144 x 192 (trellis, ribbons, weeds and ladybugs, src/garden_marks.lua)
    },
    spare = { 1168, 640, 768, 192 },      -- (16 fence pictures of 96 x 96)
  },
  fenceSpan = { file = "fence_span.png", base = { 35.6, 38.4 } },

  -- old tools.png icon number (data/tools.lua icon) -> painted icon pose.
  -- Icons not listed keep the old picture until Gemini paints them.
  -- (goods with no number go by their ID.)
  toolIcons = { [1] = "broadfork", [3] = "seeds", [4] = "can", [15] = "shovel", [8] = "firewood",
                -- Claude's Canva icons (base.craft_icons, 2026-12-08)
                [2] = "rake", [6] = "scythe", [7] = "mulch", [9] = "stone", [10] = "fibre",
                [11] = "bee_hotel", [12] = "big_can", [16] = "earth", [17] = "axe",
                [18] = "scarecrow", [19] = "chime",
                [20] = "push_mower", [21] = "wheel_hoe", [22] = "push_seeder", [23] = "garden_fork",
                -- Gemini's backpack and crafting icons (base.goods_icons, 2026-12-22)
                [13] = "roast_carrots", [14] = "carrot_soup",
                [101] = "hickory_nuts", [102] = "black_walnuts", [103] = "hazelnuts", [104] = "pawpaws",
                [105] = "serviceberries", [106] = "prickly_ash", [107] = "sumac", [108] = "lilac",
                [109] = "sap_pail", [110] = "sap_pail", [111] = "maple_syrup", [112] = "birch_syrup",
                [113] = "sap_tap", [114] = "sumac_ade", [116] = "honey", [117] = "beeswax",
                [118] = "beehive", [119] = "honey_carrots", [120] = "cold_frame", [121] = "low_tunnel",
                [122] = "poly_tunnel", [123] = "wheelbarrow", [124] = "slat_crate", [125] = "bug_net",
                [126] = "spoiled", ["base.egg"] = "eggs", ["base.blue_egg"] = "blue_eggs", ["base.coop"] = "coop",
                ["base.butter_tart"] = "butter_tart", ["base.rye_loaf"] = "rye_loaf", ["base.onion_pie"] = "onion_pie" },

  sheets = {
    -- Shrubs (data/plants.lua, 2026-12-10). Rows: serviceberry, hazelnut,
    -- prickly ash, sumac, dogwood, lilac. Gemini painted the serviceberry,
    -- all six (hazelnut, prickly ash and lilac: tools/pack_game_art.py). Each kind has a plain
    -- pose and "<kind>_fruit" (berries, nuts or flowers in season).
    ["base.shrubs"] = {
      file = "shrubs.png", frame = { 96, 96 }, anchor = { 48, 94 },
      poses = {
        serviceberry = { row = 1, frames = { 2 } }, serviceberry_fruit = { row = 1, frames = { 1 } },
        hazelnut = { row = 2, frames = { 1 } },     hazelnut_fruit = { row = 2, frames = { 2 } },
        prickly_ash = { row = 3, frames = { 2 } },  prickly_ash_fruit = { row = 3, frames = { 1 } },
        sumac = { row = 4, frames = { 1 } },        sumac_fruit = { row = 4, frames = { 1 } },
        dogwood = { row = 5, frames = { 1 } },      dogwood_fruit = { row = 5, frames = { 1 } },
        lilac = { row = 6, frames = { 1 } },        lilac_fruit = { row = 6, frames = { 2 } },
      },
    },
    -- Nut trees and the pawpaw (tools/pack_game_art.py; which season shows which: data/tree_art.lua "own")
    ["base.nut_trees"] = {
      file = "nut_trees.png", frame = { 176, 184 }, anchor = { 88, 182 },
      poses = { hickory = { row = 1, frames = { 1 } }, hickory_autumn = { row = 1, frames = { 2 } },
                walnut = { row = 2, frames = { 1 } }, walnut_autumn = { row = 2, frames = { 2 } } },
    },
    ["base.pawpaw"] = {
      file = "pawpaw.png", frame = { 112, 104 }, anchor = { 56, 102 },
      poses = { pawpaw = { row = 1, frames = { 1 } }, pawpaw_fruit = { row = 1, frames = { 2 } } },
    },
    -- Gemini's 13 crop rows (packed from art_raw/crops_*.png, 2026-12-08)
    ["base.crops"] = {
      file = "crops.png", frame = { 48, 48 }, anchor = { 24, 46 },
      poses = cropPoses,
    },
    -- Gemini's trees (packed from art_raw/, 2026-12-08). Rows: 1 sugar maple,
    -- 2 red oak, 3 white birch, 4 white cedar (autumn has no cedar row: an
    -- evergreen keeps its summer picture). Winter: 1 bare tree, 2 snowy conifer.
    -- Frame 2 is the crown in the wind. data/tree_art.lua says which tree is which.
    ["base.trees_summer"] = {
      file = "trees_summer.png", frame = { 168, 252 }, anchor = { 84, 250 },
      poses = { maple = { row = 1, frames = { 1, 2 }, fps = 1 }, oak = { row = 2, frames = { 1, 2 }, fps = 1 },
                birch = { row = 3, frames = { 1, 2 }, fps = 1 }, cedar = { row = 4, frames = { 1, 2 }, fps = 1 } },
    },
    ["base.trees_autumn"] = {
      file = "trees_autumn.png", frame = { 168, 252 }, anchor = { 84, 250 },
      poses = { maple = { row = 1, frames = { 1, 2 }, fps = 1 }, oak = { row = 2, frames = { 1, 2 }, fps = 1 },
                birch = { row = 3, frames = { 1, 2 }, fps = 1 } },
    },
    ["base.trees_winter"] = {
      file = "trees_winter.png", frame = { 168, 252 }, anchor = { 84, 250 },
      poses = { bare = { row = 1, frames = { 1 } }, snowy = { row = 1, frames = { 2 } } },
    },
    -- Gemini's meadow and scenery (art_raw/scenery/, 2026-12-08)
    ["base.wildflowers"] = {
      file = "wildflowers.png", frame = { 48, 48 }, anchor = { 24, 46 },
      poses = { daisy = { row = 1, frames = { 1 } }, susan = { row = 1, frames = { 2 } },
                aster = { row = 1, frames = { 3 } } },
    },
    -- the meadow in winter: dead stalks with a little snow, in the order of
    -- sprites.meadow (src/sprites.lua), then tall grass, upright and bent by the wind
    ["base.winter_meadow"] = {
      file = "winter_meadow.png", frame = { 48, 48 }, anchor = { 24, 46 },
      poses = { plant1 = { row = 1, frames = { 1 } }, plant2 = { row = 1, frames = { 2 } },
                plant3 = { row = 1, frames = { 3 } }, plant4 = { row = 1, frames = { 4 } },
                plant5 = { row = 1, frames = { 5 } }, plant6 = { row = 1, frames = { 6 } },
                tuft = { row = 1, frames = { 7 } }, tuft_wind = { row = 1, frames = { 7, 8 }, fps = 1 } },
    },
    -- lying about (src/pickups.lua), and marks on a bed (src/garden_marks.lua)
    ["base.small_things"] = {
      file = "small_things.png", frame = { 48, 32 }, anchor = { 24, 30 },
      poses = { branch = { row = 1, frames = { 1 } }, stone = { row = 1, frames = { 2 } },
                weeds = { row = 1, frames = { 3 } }, ladybug = { row = 1, frames = { 4 } } },
    },
    -- the cut flowers before they bloom (data/crops.lua): a sprout, then in bud
    ["base.young_flowers"] = {
      file = "young_flowers.png", frame = { 48, 48 }, anchor = { 24, 46 },
      poses = { daisy_1 = { row = 1, frames = { 1 } }, daisy_2 = { row = 1, frames = { 2 } },
                susan_1 = { row = 1, frames = { 3 } }, susan_2 = { row = 1, frames = { 4 } },
                aster_1 = { row = 1, frames = { 5 } }, aster_2 = { row = 1, frames = { 6 } } },
    },
    -- seedlings in clay pots, for the potting bench, the farm stand and the bag
    ["base.seedling_pots"] = {
      file = "seedling_pots.png", frame = { 48, 48 }, anchor = { 24, 46 },
      poses = { ["base.tomato"] = { row = 1, frames = { 1 } }, ["base.pepper"] = { row = 1, frames = { 2 } },
                ["base.squash"] = { row = 1, frames = { 3 } }, ["base.cauliflower"] = { row = 1, frames = { 4 } },
                ["base.bok_choy"] = { row = 1, frames = { 5 } }, ["base.gai_lan"] = { row = 1, frames = { 6 } } },
    },
    -- hens (src/hen_draw.lua): a row a breed (data/breeds.lua row); standing,
    -- a step, pecking, walking away. And their coop, in summer and winter.
    ["base.hens"] = { file = "hens.png", frame = { 48, 48 }, anchor = { 24, 46 }, poses = {} },
    ["base.coop"] = {
      file = "coop.png", frame = { 96, 96 }, anchor = { 48, 94 },
      poses = { coop = { row = 1, frames = { 1 } }, coop_winter = { row = 1, frames = { 2 } } },
    },
    -- glass and plastic to grow under (tools/pack_see_through.py): the cold
    -- frame, and a tile of low tunnel on its own, at the front end of a run, in
    -- the middle, and at the back end. Second row: in snow. The anchor is the
    -- middle of the tile. The tunnel runs down a column; mirrored, along a row.
    ["base.covers"] = {
      file = "covers.png", frame = { 92, 108 }, anchor = { 46, 86 },
      poses = {
        cold_frame = { row = 1, frames = { 1 } }, alone = { row = 1, frames = { 2 } }, front = { row = 1, frames = { 3 } },
        middle = { row = 1, frames = { 4 } }, back = { row = 1, frames = { 5 } },
        cold_frame_winter = { row = 2, frames = { 1 } }, alone_winter = { row = 2, frames = { 2 } },
        front_winter = { row = 2, frames = { 3 } }, middle_winter = { row = 2, frames = { 4 } }, back_winter = { row = 2, frames = { 5 } },
      },
    },
    -- small farm things that used to be boxes (tools/pack_see_through.py)
    ["base.farm_things"] = {
      file = "farm_things.png", frame = { 112, 96 }, anchor = { 56, 90 },
      poses = {
        bee_hotel = { row = 1, frames = { 1 } }, chime = { row = 1, frames = { 2 } }, chime_blown = { row = 1, frames = { 3 } },
        sign = { row = 1, frames = { 4 } }, signs = { row = 1, frames = { 5 } },
        gatepost = { row = 2, frames = { 1 } }, stake = { row = 2, frames = { 2 } },
        canoe = { row = 2, frames = { 3 } }, canoe_near = { row = 2, frames = { 4 } },
      },
    },
    -- insects (data/insects.lua row): wings up, wings down, facing left
    ["base.insects"] = { file = "insects.png", frame = { 24, 24 }, anchor = { 12, 12 }, poses = {} },
    -- three grass tufts, each upright then bent; in the wind they flip
    -- between the two about once a second (chunky, cheap: no swaying maths)
    ["base.tufts"] = {
      file = "tufts.png", frame = { 48, 48 }, anchor = { 24, 46 },
      poses = {
        tuft1 = { row = 1, frames = { 1 } }, tuft1_wind = { row = 1, frames = { 1, 2 }, fps = 1 },
        tuft2 = { row = 1, frames = { 3 } }, tuft2_wind = { row = 1, frames = { 3, 4 }, fps = 1 },
        tuft3 = { row = 1, frames = { 5 } }, tuft3_wind = { row = 1, frames = { 5, 6 }, fps = 1 },
      },
    },
    -- The water's edge (Hans, 2026-12-11): stand-ins until ComfyUI paints
    -- them (tools/make_waterside_standins.py; batch 29_waterside). Two big
    -- cattail clumps for pond banks, lily pads lying flat on the water
    -- (with and without a flower), and a drooping willow, still and windy.
    ["base.waterside"] = {
      file = "waterside_cattails.png", frame = { 64, 96 }, anchor = { 32, 94 },
      poses = { cattails1 = { row = 1, frames = { 1 } }, cattails2 = { row = 1, frames = { 2 } } },
    },
    ["base.lily"] = {
      file = "waterside_lily.png", frame = { 64, 40 }, anchor = { 32, 20 },
      poses = { flower = { row = 1, frames = { 1 } }, pads = { row = 1, frames = { 2 } } },
    },
    -- Gemini's willow and white pine (tools/pack_gemini_pieces.py, 2026-12-21).
    -- (one frame wide, so they fit the shared picture: row 1 still, row 2 windy;
    -- drawn at 1.2x so they stand as big as the other trees)
    ["base.willow"] = {
      file = "willow.png", frame = { 160, 200 }, anchor = { 80, 198 },
      poses = { willow = { row = 1, frames = { 1 } }, willow_wind = { row = 2, frames = { 1 } } },
    },
    ["base.white_pine"] = {
      file = "white_pine.png", frame = { 160, 200 }, anchor = { 80, 198 },
      poses = { pine = { row = 1, frames = { 1 } }, pine_wind = { row = 2, frames = { 1 } } },
    },
    -- Gemini's mossy boulder and scarecrow (tools/pack_gemini_pieces.py)
    ["base.boulder"] = {
      file = "boulder.png", frame = { 96, 80 }, anchor = { 48, 74 },
      poses = { still = { row = 1, frames = { 1 } } },
    },
    ["base.scarecrow"] = {
      file = "scarecrow.png", frame = { 96, 112 }, anchor = { 48, 110 },
      poses = { still = { row = 1, frames = { 1 } } },
    },
    -- small rock, mossy boulder, hollow log, cattails, reeds, milkweed
    ["base.scenery"] = {
      file = "scenery.png", frame = { 48, 48 }, anchor = { 24, 46 },
      poses = {
        rock = { row = 1, frames = { 1 } }, boulder = { row = 1, frames = { 2 } },
        log = { row = 1, frames = { 3 } }, cattails = { row = 1, frames = { 4 } },
        reeds = { row = 1, frames = { 5 } }, milkweed = { row = 1, frames = { 6 } },
      },
    },
    -- Gemini's townspeople (tools/pack_town.py): one row each, frame 1 =
    -- standing (also used while walking, with a little bob), frame 2 = talking.
    -- Who uses which row: "painted" in data/villagers.lua.
    ["base.villagers"] = {
      file = "villagers.png", frame = { 80, 112 }, anchor = { 40, 110 },
      -- how big they're drawn. Thea is 0.66 (data/heroes.lua), about as high as a door;
      -- at full size the grown-ups were nearly twice her height, so she looked like a child
      size = 0.6,
      poses = {
        marguerite = { row = 1, frames = { 1 } }, marguerite_talk = { row = 1, frames = { 2 } },
        owen = { row = 2, frames = { 1 } },       owen_talk = { row = 2, frames = { 2 } },
        paloma = { row = 3, frames = { 1 } },     paloma_talk = { row = 3, frames = { 2 } },
        fisher = { row = 4, frames = { 1 } },     fisher_talk = { row = 4, frames = { 2 } },
        botanist = { row = 5, frames = { 1 } },   botanist_talk = { row = 5, frames = { 2 } },
        farmer = { row = 6, frames = { 1 } },     farmer_talk = { row = 6, frames = { 2 } },
        girl = { row = 7, frames = { 1 } },       girl_talk = { row = 7, frames = { 2 } },
        grandma = { row = 8, frames = { 1 } },    grandma_talk = { row = 8, frames = { 2 } },
        -- and for each, <name>_walk, <name>_back and <name>_walk_back (added near the end of this file)
      },
    },
    -- Ambrose the baker: a stand-in made from Owen's pictures
    -- (tools/make_bakery_standins.py), until he has his own
    ["base.baker"] = {
      file = "baker.png", frame = { 80, 112 }, anchor = { 40, 110 }, size = 0.6,
      poses = { baker = { row = 1, frames = { 1 } }, baker_talk = { row = 1, frames = { 2 } },
                baker_walk = { row = 1, frames = { 3, 1 }, fps = 4 }, baker_back = { row = 1, frames = { 4 } },
                baker_walk_back = { row = 1, frames = { 5, 4 }, fps = 4 } },
    },
    -- the bakery's food (the same tool)
    ["base.bakery_icons"] = {
      file = "bakery_icons.png", frame = { 64, 64 }, anchor = { 32, 32 },
      poses = { butter_tart = { row = 1, frames = { 1 } }, rye_loaf = { row = 1, frames = { 2 } },
                onion_pie = { row = 1, frames = { 3 } } },
    },
    -- town props on the village green (tools/pack_town.py)
    -- ChatGPT's market stalls (art_raw/town_sheets, 2026-12-15): the green's
    -- market tables ("!" in the village), a different stall by column
    ["base.market_stalls"] = {
      file = "market_stalls.png", frame = { 160, 144 }, anchor = { 80, 136 },
      poses = { stall1 = { row = 1, frames = { 1 } }, stall2 = { row = 1, frames = { 2 } },
                stall3 = { row = 1, frames = { 3 } } },
    },
    ["base.town_props"] = {
      file = "town_props.png", frame = { 128, 112 }, anchor = { 64, 104 },
      poses = { table = { row = 1, frames = { 1 } }, bench = { row = 1, frames = { 2 } },
                -- the barn's insides
                hay = { row = 1, frames = { 3 } }, trough = { row = 1, frames = { 4 } },
                nests = { row = 1, frames = { 5 } } },
    },
    -- Hans's Gemini furniture and outdoor things (2026-12-22), cut by
    -- tools/pack_game_art.py; drawn by src/furniture.lua. The anchor is the
    -- front corner of the thing's footprint, in the middle of the frame.
    ["base.furniture"] = {
      file = "furniture.png", frame = { 96, 112 }, anchor = { 48, 110 },
      poses = require("data.furniture_art").furniture,
    },
    ["base.outdoor"] = {
      file = "outdoor.png", frame = { 128, 128 }, anchor = { 64, 126 },
      poses = require("data.furniture_art").outdoor,
    },
    -- The farmhouse's rooms, in parts one tile wide (tools/build_farmhouse_rooms.py,
    -- from Hans's flat Gemini panels). The anchor is the tile's back corner.
    -- back_ and left_ are the tall walls; low_ the cut-down front ones.
    -- back_door is for later, when the house gets inner rooms. well = the
    -- opening upstairs, with the flight showing through it.
    ["base.house_rooms"] = {
      file = "house_rooms.png", frame = { 96, 128 }, anchor = { 48, 92 },
      poses = { back_corner = { row = 1, frames = { 1 } }, back_plain = { row = 1, frames = { 2 } },
                back_window = { row = 1, frames = { 3 } }, back_cracked = { row = 1, frames = { 4 } },
                back_door = { row = 1, frames = { 5 } }, low_front = { row = 1, frames = { 6 } },
                low_side = { row = 1, frames = { 7 } }, left_corner = { row = 1, frames = { 8 } },
                left_plain = { row = 2, frames = { 1 } }, left_window = { row = 2, frames = { 2 } },
                left_cracked = { row = 2, frames = { 3 } }, stairs = { row = 2, frames = { 4 } },
                landing = { row = 2, frames = { 5 } }, fireplace = { row = 2, frames = { 6 } },
                well = { row = 2, frames = { 7 } }, fireplace_back = { row = 2, frames = { 8 } } },
    },
    ["base.well"] = {
      file = "well.png", frame = { 64, 96 }, anchor = { 32, 90 },
      poses = { still = { row = 1, frames = { 1 } } },
    },
    -- Gemini's tool icons (art_raw/icons/): can, broadfork, shovel, seed bag,
    -- firewood. toolIcons below says which old tools.png icon each replaces.
    ["base.tool_icons"] = {
      file = "tool_icons.png", frame = { 64, 64 }, anchor = { 32, 32 },
      poses = { can = { row = 1, frames = { 1 } }, broadfork = { row = 1, frames = { 2 } },
                shovel = { row = 1, frames = { 3 } }, seeds = { row = 1, frames = { 4 } },
                firewood = { row = 1, frames = { 5 } } },
    },
    -- Claude's Canva icons (art_raw/icons_canva/, one row each). The bug net
    -- and crate now use Hans's paintings in base.goods_icons instead.
    ["base.craft_icons"] = {
      file = "craft_icons.png", frame = { 64, 64 }, anchor = { 32, 32 },
      poses = { rake = { row = 1, frames = { 1 } }, scythe = { row = 2, frames = { 1 } },
                axe = { row = 3, frames = { 1 } }, mulch = { row = 4, frames = { 1 } },
                stone = { row = 5, frames = { 1 } }, fibre = { row = 6, frames = { 1 } },
                bee_hotel = { row = 7, frames = { 1 } }, scarecrow = { row = 8, frames = { 1 } },
                chime = { row = 9, frames = { 1 } }, net = { row = 10, frames = { 1 } },
                crate = { row = 11, frames = { 1 } }, earth = { row = 12, frames = { 1 } } },
    },
    -- Gemini's backpack and crafting icons (tools/pack_game_art.py "ICONS"). perch and
    -- paint_tin wait for a use: paint tins in the shop show their own colour instead.
    ["base.goods_icons"] = {
      file = "goods_icons.png", frame = { 64, 64 }, anchor = { 32, 32 },
      poses = { hickory_nuts = { row = 1, frames = { 1 } }, black_walnuts = { row = 1, frames = { 2 } },
                hazelnuts = { row = 1, frames = { 3 } }, pawpaws = { row = 1, frames = { 4 } },
                serviceberries = { row = 1, frames = { 5 } }, prickly_ash = { row = 1, frames = { 6 } },
                sumac = { row = 1, frames = { 7 } }, lilac = { row = 1, frames = { 8 } },
                sap_pail = { row = 2, frames = { 1 } }, maple_syrup = { row = 2, frames = { 2 } },
                birch_syrup = { row = 2, frames = { 3 } }, beeswax = { row = 2, frames = { 4 } },
                roast_carrots = { row = 2, frames = { 5 } }, carrot_soup = { row = 2, frames = { 6 } },
                honey_carrots = { row = 2, frames = { 7 } }, sumac_ade = { row = 2, frames = { 8 } },
                cold_frame = { row = 3, frames = { 1 } }, low_tunnel = { row = 3, frames = { 2 } },
                poly_tunnel = { row = 3, frames = { 3 } }, wheelbarrow = { row = 3, frames = { 4 } },
                beehive = { row = 3, frames = { 5 } }, sap_tap = { row = 3, frames = { 6 } },
                honey = { row = 3, frames = { 7 } }, perch = { row = 3, frames = { 8 } },
                spoiled = { row = 4, frames = { 1 } }, bug_net = { row = 4, frames = { 2 } },
                slat_crate = { row = 4, frames = { 3 } }, paint_tin = { row = 4, frames = { 4 } },
                eggs = { row = 4, frames = { 5 } }, blue_eggs = { row = 4, frames = { 6 } },
                big_can = { row = 4, frames = { 7 } } },
    },
    -- Push tools and the garden fork, from the side, facing right. All are
    -- Hans's Gemini paintings (tools/make_push_tools.py)
    ["base.push_tools"] = {
      file = "push_tools.png", frame = { 64, 64 }, anchor = { 32, 60 },
      poses = { push_mower = { row = 1, frames = { 1 } }, wheel_hoe = { row = 1, frames = { 2 } },
                push_seeder = { row = 1, frames = { 3 } }, garden_fork = { row = 1, frames = { 4 } } },
    },
    -- The broadfork in her hands (tools/make_broadfork.py): carried, half in the ground,
    -- all the way in. The crossbar is 56 pixels down in every picture.
    ["base.broadfork"] = {
      file = "broadfork.png", frame = { 64, 80 }, anchor = { 32, 56 },
      poses = {
        carry_front = { row = 1, frames = { 1 } }, half_front = { row = 1, frames = { 2 } }, down_front = { row = 1, frames = { 3 } },
        carry_back  = { row = 2, frames = { 1 } }, half_back  = { row = 2, frames = { 2 } }, down_back  = { row = 2, frames = { 3 } },
      },
    },
    -- Canva workbench (art_raw/workbench/), not placed in the game yet
    ["base.workbench"] = {
      file = "workbench.png", frame = { 128, 112 }, anchor = { 64, 108 },
      poses = { still = { row = 1, frames = { 1 } } },
    },
    -- From painted test batch 1 (docs/AI_HANDOFF.md, 2026-12-07)
    ["base.maple_summer"] = {
      file = "maple_summer.png", frame = { 96, 144 }, anchor = { 48, 142 },
      poses = {
        still = { row = 1, frames = { 1 } },
        windy = { row = 1, frames = { 1, 2 }, fps = 1 },
      },
    },
    -- Optional run_bottomleft, run_topleft, run_bottomright, run_topright
    -- (run_front/back on chibi sheets). Until painted, double the walk cadence.
    ["base.thea_walk"] = {
      file = "thea_walk.png", frame = { 64, 96 }, anchor = { 32, 94 },
      -- rows face bottom-left, top-left, bottom-right, top-right
      poses = {
        stand_bottomleft  = { row = 1, frames = { 1 } },
        walk_bottomleft = { row = 1, frames = { 2 } },   -- stride only (no standing between steps)
        stand_topleft     = { row = 2, frames = { 1 } },
        walk_topleft = { row = 2, frames = { 2 } },   -- stride only (no standing between steps)
        stand_bottomright = { row = 3, frames = { 1 } },
        walk_bottomright = { row = 3, frames = { 2 } },   -- stride only (no standing between steps)
        stand_topright    = { row = 4, frames = { 1 } },
        walk_topright = { row = 4, frames = { 2 } },   -- stride only (no standing between steps)
      },
    },
    -- Chibi Thea walking (asked of Gemini 2026-12-08; skipped until the file
    -- arrives). Two rows: 1 facing bottom-right (toward us), 2 facing
    -- top-right (away); the game mirrors them for the left-hand directions.
    -- Three frames each: standing, left foot forward, right foot forward.
    -- Standing is only for standing still; the walk is left, right, left,
    -- right with no standing picture between (Hans, 2026-12-08), four a second
    -- (three looked jerky, Hans 2026-12-09), with a soft rise and fall per step
    -- (player.lua stepLift). Frames are lined up by tools/centre_frames.py.
    ["base.thea_chibi_walk"] = {
      file = "thea_chibi_walk.png", frame = { 64, 96 }, anchor = { 32, 94 },
      poses = {
        stand_front = { row = 1, frames = { 1 } },
        walk_front  = { row = 1, frames = { 2, 1, 3, 1 }, fps = 6 },   -- step, together, step, together
        stand_back  = { row = 2, frames = { 1 } },
        walk_back   = { row = 2, frames = { 2, 1, 3, 1 }, fps = 6 },
        work_front  = { row = 1, frames = { 2 } },     -- (Thea's jobs: base.thea_jobs)
        work_back   = { row = 2, frames = { 2 } },
      },
      -- her tool hand in each picture, by row (pixels in the frame; data/held_tools.lua)
      hands = { { { 47, 62 }, { 51, 60 }, { 44, 58 } }, { { 47, 62 }, { 53, 59 }, { 56, 52 } } },
    },
    -- Gemini's simpler chibi Thea at work (art_raw/thea_chibi/): she faces
    -- right; the game mirrors her for left. 1 = wind-up, 2 = the stroke.
    -- time is the action's progress (0 to 1), so fps 2 shows both pictures.
    ["base.thea_tools"] = {
      file = "thea_tools.png", frame = { 112, 96 }, anchor = { 56, 94 },
      poses = {
        hoe    = { row = 1, frames = { 1, 2 }, fps = 2 },
        sickle = { row = 2, frames = { 1, 2 }, fps = 2 },
        net    = { row = 3, frames = { 1, 2 }, fps = 2 },
      },
    },
    -- Thea at work in her usual clothes, hands empty (Hans's Gemini paintings, 2026-12-22,
    -- tools/pack_thea_jobs.py). The tool is put in her hands (data/held_tools.lua).
    -- Pictures: wind-up, stroke, arms out, crouch, hands out (back row: standing).
    ["base.thea_jobs"] = {
      file = "thea_jobs.png", frame = { 96, 100 }, anchor = { 48, 98 },
      poses = {
        windup_front = { row = 1, frames = { 1 } }, windup_back = { row = 2, frames = { 1 } },
        work_front   = { row = 1, frames = { 2 } }, work_back   = { row = 2, frames = { 2 } },
        arms_front   = { row = 1, frames = { 3 } }, arms_back   = { row = 2, frames = { 3 } },
        reach_front  = { row = 1, frames = { 4 } }, reach_back  = { row = 2, frames = { 4 } },
        out_front    = { row = 1, frames = { 5 } }, stand_back  = { row = 2, frames = { 5 } },
        -- a fist round each broadfork handle; _over is drawn on top of the fork (tools/two_hands.py)
        grip_front   = { row = 1, frames = { 6 } }, grip_front_over = { row = 1, frames = { 7 } },
      },
      hands = {
        { { 35, 36, front = true }, { 57, 72, front = true }, { 72, 67 }, { 67, 88 }, { 62, 60, front = true },
          { 60.5, 60, front = true }, { 60.5, 60 } },
        { { 32, 33 }, { 60, 70 }, { 75, 60 }, { 67, 87 }, { 62, 69 } },
      },
    },
    -- Outfits with their own pictures (data/outfits.lua "sheet", packed by
    -- tools/pack_outfit.py). Rows: front, back. Pictures: standing, step, other
    -- step, work, reach. hands = her tool hand in each picture, by row (pixels in the
    -- frame); the tool is drawn just behind it (data/held_tools.lua).
    -- front = true: that hand is in front of her body, so the tool is drawn over
    -- her and the hand once more over the tool (src/player.lua).
    -- The raincoat is Hans's Gemini painting (2026-12-22).
    ["base.thea_raincoat"] = {
      file = "thea_raincoat.png", frame = { 96, 100 }, anchor = { 48, 98 },
      poses = {
        stand_front = { row = 1, frames = { 1 } },
        walk_front  = { row = 1, frames = { 2, 1, 3, 1 }, fps = 6 },
        work_front  = { row = 1, frames = { 4 } },
        reach_front = { row = 1, frames = { 5 } },
        grip_front  = { row = 1, frames = { 6 } }, grip_front_over = { row = 1, frames = { 7 } },   -- (as above)
        stand_back  = { row = 2, frames = { 1 } },
        walk_back   = { row = 2, frames = { 2, 1, 3, 1 }, fps = 6 },
        work_back   = { row = 2, frames = { 4 } },
        reach_back  = { row = 2, frames = { 5 } },
      },
      hands = {
        { { 63, 67 }, { 68, 66 }, { 68, 66 }, { 59, 67, front = true }, { 66, 87 },
          { 59.5, 65, front = true }, { 59.5, 65 } },
        { { 62, 68 }, { 68, 67 }, { 68, 66 }, { 67, 62 }, { 69, 86 } },
      },
    },
    -- Leo (ID "theo"), the boy hero (data/heroes.lua): Hans's Gemini painting (2026-12-22),
    -- packed like an outfit (tools/pack_outfit.py), hands empty. His two front steps came out
    -- the same; a new painting is in Gemini batch 4.
    ["base.theo_walk"] = {
      file = "theo_walk.png", frame = { 96, 100 }, anchor = { 48, 98 },
      poses = {
        stand_front = { row = 1, frames = { 1 } },
        walk_front  = { row = 1, frames = { 2, 1, 3, 1 }, fps = 6 },
        work_front  = { row = 1, frames = { 4 } },
        reach_front = { row = 1, frames = { 5 } },
        stand_back  = { row = 2, frames = { 1 } },
        walk_back   = { row = 2, frames = { 2, 1, 3, 1 }, fps = 6 },
        work_back   = { row = 2, frames = { 4 } },
        reach_back  = { row = 2, frames = { 5 } },
      },
      hands = {
        { { 62, 64 }, { 67, 67 }, { 67, 66 }, { 59, 66, front = true }, { 66, 87 } },
        { { 61, 69 }, { 66, 68 }, { 66, 65 }, { 67, 62 }, { 68, 86 } },
      },
    },
    ["base.thea_water"] = {
      file = "thea_water.png", frame = { 80, 96 }, anchor = { 40, 94 },
      -- same rows as thea_walk; 1 = can held up, 2 = pouring
      poses = {
        water_bottomleft  = { row = 1, frames = { 1, 2 }, fps = 2 },
        water_topleft     = { row = 2, frames = { 1, 2 }, fps = 2 },
        water_bottomright = { row = 3, frames = { 1, 2 }, fps = 2 },
        water_topright    = { row = 4, frames = { 1, 2 }, fps = 2 },
      },
    },
    ["base.canada_goose"] = {
      file = "canada_goose.png", frame = {64,64}, anchor = {32,62},
      -- facing left: standing, walking, eating, resting
      poses = { stand = {row=1, frames={1}}, walk = {row=1, frames={2,1}, fps=4},
                eat = {row=1, frames={3,1}, fps=1}, rest = {row=1, frames={4}} },
    },
    -- Gemini's raccoon, facing right: standing, walking, eating, resting
    ["base.raccoon_painted"] = {
      file = "raccoon.png", frame = { 64, 48 }, anchor = { 32, 46 },
      poses = {
        sit  = { row = 1, frames = { 1 } },               -- (stands and looks)
        prowl = { row = 1, frames = { 2, 1 }, fps = 4 },
        eat  = { row = 1, frames = { 3, 1 }, fps = 1 },   -- nibble, look up
        rest = { row = 1, frames = { 4 } },
      },
    },
    -- The red fox, cut from Hans's Gemini field picture (tools/pack_gemini_heroes.py).
    -- It faces right; the game mirrors it. "front" heads down the screen, "back" up.
    ["base.red_fox_painted"] = {
      file = "red_fox.png", frame = { 80, 56 }, anchor = { 40, 54 },
      poses = {
        stand      = { row = 1, frames = { 1 } },
        walk_front = { row = 1, frames = { 2, 4 }, fps = 5 },
        walk_back  = { row = 1, frames = { 4, 5 }, fps = 5 },
        sit        = { row = 1, frames = { 6 } },
        curl       = { row = 1, frames = { 7 } },
      },
    },
    ["base.cottontail_painted"] = {
      file = "cottontail.png", frame = { 48, 48 }, anchor = { 24, 46 },
      -- row 1 facing us, row 2 facing away; hop A, hop B, sitting
      poses = {
        hop_front  = { row = 1, frames = { 1, 2 }, fps = 2 },
        sit_front  = { row = 1, frames = { 3 } },
        hop_back   = { row = 2, frames = { 1, 2 }, fps = 2 },
        sit_back   = { row = 2, frames = { 3 } },
      },
    },
  },
}

-- Every villager walks the same way: a step, then feet together (Hans's Gemini
-- paintings, 2026-12-22). Columns: standing, talking, step, back, step from behind.
do
  local poses, more = painted.sheets["base.villagers"].poses, {}
  for name, pose in pairs(poses) do
    if not name:find("_talk") then
      more[name .. "_walk"] = { row = pose.row, frames = { 3, 1 }, fps = 4 }
      more[name .. "_back"] = { row = pose.row, frames = { 4 } }
      more[name .. "_walk_back"] = { row = pose.row, frames = { 5, 4 }, fps = 4 }
    end
  end
  for name, pose in pairs(more) do poses[name] = pose end
end

-- Optional companion sheets share the cottontail's two rows of three poses.
for _, species in ipairs({"barn_cat", "cottontail", "red_fox", "rescue_raccoon"}) do
  for _, look in ipairs({"young", "grown", "grand"}) do
    local rescue = species == "rescue_raccoon"
    if not (rescue and look == "young") and not (look == "grown" and (rescue or species == "cottontail")) then
      local name = species.."_"..look
      local size = look == "grand" and 96 or 48
      painted.sheets["base."..name] = {
        file = name..".png", frame = {size,size}, anchor = {size/2,size-2},
        companionLook = look,
        poses = painted.sheets["base.cottontail_painted"].poses,
      }
    end
  end
end
return painted
