-- data/animals.lua: every wild animal, as plain numbers you can tweak.
-- Distances are in game pixels. The game world is 360x360 pixels, drawn 2x bigger.
-- One tile is 24x24 pixels.

return {
  ["base.raccoon"] = {
    guide = "I found little handprints in the mud this morning. Raccoons use sensitive front paws to feel for food at night.",
    size = "medium",       -- what can catch it (data/catching.lua): a crate
    name = "Raccoon",
    sprite = "assets/sprites/raccoon.png",  -- faces left; flipped to face right
    walkSpeed = 45,        -- pixels per second while sneaking toward the crop
    runSpeed = 135,         -- pixels per second when startled
    -- Raccoons are nocturnal: it comes at most once a night, only after dark,
    -- and only if something is growing. Each night it sets out between these
    -- many hours after sunset (sunset changes with the season), but never
    -- later than latestVisit (9:30 PM). Shooed or swept, it goes home until
    -- the next night. If Thea is asleep before it comes, it helps itself to
    -- one crop overnight.
    visitAfterSunset = { 0.5, 1.5 },
    latestVisit = 21.5,
    firstNight = 2,        -- never on a new farm's first night (Hans and ChatGPT, 2026-12-24)
    comesEvery = 3,        -- it only turns up one night in this many (Hans, 2026-12-22: crops take longer now)
    -- Raccoons don't truly hibernate, but they stay in their dens through
    -- cold snaps and snowy nights.
    staysHomeIn = { ["base.snow"] = true, ["base.frost"] = true },
    eatTime = 8,           -- seconds it must stay at the crop to eat it (was 5; playtest, Hans 2026-12-22)
    reach = 48,            -- how close Thea's feet must be to shoo (A) or sweep (B) it, about 2 tiles
    spookDistance = 36,    -- how close to a crop guarded by a scarecrow it gets before the fright (1.5 tiles)
    -- It raids crops, so deterrents work on it (data/deterrents.lua, src/deterrents.lua).
    -- learn = nights of meeting a kind of deterrent before it stops caring
    --         about that kind (it starts caring less halfway). A kind not
    --         listed here doesn't bother it at all.
    -- forget = how much it forgets each night it doesn't meet a kind.
    -- Raccoons are bold and quick learners, so noise wears off sooner than a
    -- figure that looks like a person.
    pest = { learn = { sight = 12, sound = 8 }, forget = 1 },
  },

  -- ------------------------------------------------------------------
  -- Animals Thea can tame. Wild ones visit during their hours, wander the
  -- farm, and slowly come to trust her if she offers food. A gentle sweep
  -- with whatever she holds (B) tires one out; a tired animal sits down to rest, and
  -- food offered then counts for much more. Nobody ever gets hurt: a tired
  -- animal just has a sit. Once it trusts Thea enough, it's tame and stays.
  -- frame = which row of assets/sprites/critters.png (walk A, walk B, resting)
  -- A wilderness catch is a separate individual from the nightly crop raider.
  ["base.rescue_raccoon"] = {
    job = { kind = "forager", chance = { 0.10, 0.15, 0.20, 0.25 }, offset = 4 },
    training = { lessonsPerLevel = 3, maxSkill = 3, treat = "carrot", skipChance = 0.1, petFirst = true },
    id = "base.rescue_raccoon", name = "Raccoon", walkSpeed = 45, runSpeed = 135,
    trustNeeded = 3, petEnergy = 2, rescue = true,
    tameNote = "It wears a red scarf and comes to the bell.",
  },
  ["base.barn_cat"] = {
    job = { kind = "mouser", chance = { 0.10, 0.15, 0.20, 0.25 }, offset = 0 },
    training = { lessonsPerLevel = 3, maxSkill = 3, treat = "carrot", skipChance = 0.1, petFirst = true },
    guide = "Two ears swivelled towards a rustle in the hay. Cats can turn each ear separately to track a sound.",
    size = "small",
    name = "Barn cat", frame = 1,
    -- ChatGPT's pixel cat: two rows (facing the viewer, facing away), eight
    -- columns (idle 1-2, walk 3-6, sitting 7, asleep 8). Made by
    -- tools/sprites_chatgpt/barn_cat.py; see docs/sprites/barn_cat.md.
    sheet = "assets/sprites/barn_cat.png",
    startsTame = true,     -- she comes with the farm
    -- What a pet does, depending on where Thea is and what she's doing
    -- (src/critters.lua petMode). Only "home" and "combat" happen in the game
    -- so far; "outside" waits for the open world beyond the farm.
    --   wander = potters about the home area on her own
    --   follow = trots along at Thea's side
    --   come   = hurries to Thea's side and stays there for a while
    pet = { home = "wander", outside = "follow", combat = "come" },
    comeTime = 12,         -- seconds she stays by Thea after Thea sweeps at a wild animal
    walkSpeed = 60, runSpeed = 120,
    petEnergy = 5,         -- the first pet of the day cheers Thea up a little
    about = "Came with the farm. Keeps the mice out of the shed and likes a chin scratch.",
  },
  -- The other animal a new game can begin with (src/pet_page.lua): it's there in place of the
  -- barn cat, and does everything she does except the night job.
  ["base.farm_dog"] = {
    job = { kind = "guard", chance = { 0.10, 0.15, 0.20, 0.25 } },     -- (the fox's job, but not as good at it)
    training = { lessonsPerLevel = 3, maxSkill = 3, treat = "carrot", skipChance = 0.1, petFirst = true },
    guide = "Nose down, tail up, right along the fence. Dogs can smell which way an animal went, long after it's gone.",
    size = "medium",
    name = "Farm dog", frame = 1,
    collar = true,         -- painted with one, so no scarf is drawn when you're friends
    startsTame = true,
    pet = { home = "wander", outside = "follow", combat = "come" },
    comeTime = 12,
    walkSpeed = 60, runSpeed = 120,
    petEnergy = 5,
    about = "Turned up at the porch and stayed. Now and then a bark in the night sends the raccoon home.",
  },
  ["base.cottontail"] = {
    guide = "I nearly walked past a rabbit sitting still as a stone. A startled cottontail can dash away in zigzags.",
    size = "small",
    name = "Cottontail", frame = 2,
    sheet = "assets/sprites/cottontail.png",   -- ChatGPT's two-way sheet (tools/sprites_chatgpt)
    painted = "base.cottontail_painted",       -- Gemini's painted one, used first (data/painted.lua)
    -- Eastern cottontails feed at dawn and dusk; here, from early morning
    -- to evening. They're quick but tire fast.
    hours = { 6, 20 },
    walkSpeed = 35, runSpeed = 110,
    stamina = 2,           -- sweeps before it sits down to rest
    -- Shy (src/critters.lua): it bolts when Thea walks within flee pixels
    -- (less as it learns to trust her). If she stands still for calm
    -- seconds, it creeps up to see if she has a carrot.
    shy = { flee = 80, runFlee = 1.5, calm = 2.5 },
    trustNeeded = 3,       -- carrots to win it over (a tired one counts 3 at once)
    petEnergy = 2,
    -- Once tame, it helps on the farm (src/critters.lua morningJobs): each
    -- morning it nibbles the closest patches of tall grass short, as a
    -- grazing rabbit really does. It leaves wildflower meadows for the bees.
    job = { kind = "graze", tiles = { 2, 3, 4, 5 } },
    training = { lessonsPerLevel = 3, maxSkill = 3, treat = "carrot", skipChance = 0.1 },
    tameNote = "It'll keep some of the tall grass nibbled short for me.",
    about = "Shy, quick and always hungry. Nibbles clover at the field edge.",
  },
  ["base.red_fox"] = {
    guide = "I spotted two sets of tracks by the den. Both fox parents can bring food home to their pups.",
    size = "medium",
    name = "Red fox", frame = 3,
    sheet = "assets/sprites/red_fox.png",
    painted = "base.red_fox_painted",          -- used first (data/painted.lua)
    -- Foxes hunt mice along field edges from dusk into the night.
    hours = { 17, 23 },
    walkSpeed = 45, runSpeed = 140,
    stamina = 3,
    trustNeeded = 5,
    petEnergy = 2,
    -- Once tame, it patrols the farm at night. Foxes and raccoons avoid each
    -- other, so on about half the nights (chance) the raccoon turns back.
    -- Which nights comes from the day number, not a dice roll, so two
    -- players' handhelds would agree.
    job = { kind = "guard", chance = { 0.5, 0.6, 0.7, 0.8 } },
    training = { lessonsPerLevel = 3, maxSkill = 3, treat = "carrot", skipChance = 0.1 },
    tameNote = "On some nights it'll keep the raccoon away.",
    about = "Watches from the hedgerow. Patient, clever, and fond of a quiet routine.",
  },
}
