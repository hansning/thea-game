-- data/cutscenes.lua: little scenes that play in the game itself, with the
-- real farm and the real Thea (src/cutscene.lua plays them).
--
-- A scene is a list of steps, done one after another. Places are counted in
-- tiles from the farm's top-left corner (col 1, row 1), like the Tiled map;
-- rows above 1 are the lane outside the gap in the top fence.
--
--   { "black" }                      the screen starts dark
--   { "card", "Big words", "small words", seconds }   words on the dark screen
--   { "look", col, row }             the camera jumps there
--   { "fadeIn", seconds }            the dark lifts
--   { "fadeOut", seconds }           and comes back
--   { "pan", col, row, seconds }     the camera glides there (eased)
--   { "follow" }                     the camera follows Thea again
--   { "place", col, row, facing }    Thea stands there
--   { "walk", col, row }             Thea walks there at her normal speed
--   { "face", "up" / "down" / "left" / "right" }
--   { "say", "words" }               a speech box (A hurries it on)
--   { "wait", seconds }
--   { "animal", "fox" or "raccoon", col, row, pose }   an animal comes on (or changes pose:
--                                    "stand", "eat" for the raccoon, "sit" for the fox)
--   { "run", "fox", col, row, speed }   it goes there (speed in pixels a second; Thea walks at 90)
--   { "gone", "fox" }                it's off the stage
--   { "picture", "folder/name", seconds, from = { zoom, x, y }, to = { zoom, x, y } }
--                                    a painting fills the screen (assets/scenes/folder/name.jpg)
--                                    and drifts slowly; x and y slide it, -1 to 1
--   { "pictureOff" }                 back to the farm
--   { "tell", "words", extra }       the storyteller's words over a painting (extra seconds to rest)
--   { "chapter" }                    B skips to here first, not right out of the scene
--
-- Add  go = true  to a step to start the next one at the same time (the
-- camera can pan while a line of words is showing).
-- {name} in the words becomes the hero's name (Thea or Leo).

return {
  -- The opening. First "Going home" (Hans asked ChatGPT for it, 2026-12-24;
  -- docs/writing/opening_cinematic.md): five paintings, from the city to the
  -- lane, in Thea's own words. Then the farm itself, as in play: words by
  -- ChatGPT (docs/writing/intro.md), with a fox and a raccoon. Under two
  -- minutes; B skips to the farm, and B again starts the game. The pause menu
  -- can play it again. The hero is never in the paintings, so they suit
  -- whoever is playing.
  intro = {
    { "black" },
    { "place", 39.5, -4, "down" },
    { "picture", "going_home/1_city", 15, from = { 1 }, to = { 1.05 } },
    { "fadeIn", 1.5 },
    { "tell", "It's been three years since the Silence. Three years without electricity." },
    { "tell", "We learned to get by in the city. But it never got much easier." },
    { "fadeOut", 0.7 },
    { "picture", "going_home/2_letters", 14, from = { 1.02 }, to = { 1.1, 0, -0.5 } },
    { "fadeIn", 0.8 },
    { "tell", "Dad wrote that the farm was getting harder to manage without power." },
    { "tell", "They grew a little less each year. Mum always told me not to worry." },
    { "fadeOut", 0.7 },
    -- (this one keeps still)
    { "picture", "going_home/3_last_letter", 1, from = { 1.02 }, to = { 1.02 } },
    { "fadeIn", 1 },
    { "tell", "Then another letter came from Bramblewick." },
    { "wait", 0.6 },
    { "tell", "Mum and Dad were gone.", 1.5 },
    { "wait", 1.2 },
    { "tell", "I'd been thinking of leaving the city. Now I knew where to go." },
    { "fadeOut", 0.9 },
    { "picture", "going_home/4_road", 14, from = { 1.08, -0.8 }, to = { 1.08, 0.8 } },
    { "fadeIn", 1 },
    { "tell", "I packed what little I had and started walking home." },
    { "tell", "Out in the Harrows, life had always moved a little slower." },
    { "fadeOut", 0.7 },
    { "picture", "going_home/5_lane", 15, from = { 1 }, to = { 1.08 } },
    { "fadeIn", 0.8 },
    { "tell", "I wasn't sure what I'd find there. Or what I'd do when I arrived." },
    { "tell", "But for the first time in a long while, I felt like I was going somewhere." },
    { "fadeOut", 1 },
    { "pictureOff" },

    { "chapter" },
    { "black" },
    -- the old fields, gone back to meadow
    { "look", 45, 28 },
    { "place", 39.5, -4, "down" },
    { "fadeIn", 2, go = true },
    { "pan", 34, 14, 6, go = true },
    { "wait", 1.5 },
    { "say", "The fields have gone wild. Dad would call it a proper rest." },
    -- in through the gap in the top fence, down the lane
    { "follow" },
    { "walk", 39.5, 2 },
    { "walk", 39.5, 7, go = true },
    { "say", "I used to race Dad down this lane. I thought it went on forever." },
    -- a fox comes out of the grass, stops to look at her, and trots on
    -- (Hans, 2026-12-24: draw players in. The wildlife is the heart of the game)
    { "animal", "fox", 45, 11 },
    { "run", "fox", 40, 11, 80 },
    { "animal", "fox", 40, 11, "sit" },
    { "wait", 0.8 },
    { "say", "Oh! ...Hello, you." },
    { "say", "You're not even scared. I suppose this has been your farm for a while." },
    { "run", "fox", 32, 16, 110, go = true },
    { "wait", 1.4 },
    { "walk", 39, 10 },
    -- a quiet look toward the burnt barn
    { "face", "left" },
    { "wait", 0.8 },
    { "say", "The barn can wait. I'm not ready to look at it." },
    { "gone", "fox" },
    -- somebody else is already at the farmhouse's front door
    { "animal", "raccoon", 24, 21.6, "eat" },
    { "walk", 39, 21 },
    { "walk", 29.5, 21 },
    { "say", "Hey! Is that a loaf of bread?" },
    { "animal", "raccoon", 24, 21.6, "stand" },
    { "wait", 0.7 },
    { "run", "raccoon", 15, 25, 150, go = true },
    { "walk", 24, 21 },
    { "gone", "raccoon" },
    { "walk", 24, 20.4 },
    { "face", "up" },
    { "wait", 0.4 },
    { "say", "The house is still here. So am I. I can start with that." },
    { "wait", 0.4 },
  },

  -- Short looks around in the first tasks (data/quests.lua "scene"): the
  -- camera shows Thea where to go next, instead of a page to read.
  shed = {
    { "pan", 25.5, 27.5, 1.4 },
    { "say", "Dad's garden shed. All I've got is a shovel and Mum's old can, but his good tools might still be in there." },
    { "say", "The roof's caved in a little. I could shift those boards. (walk up to the shed, A)" },
    { "follow" },
    { "wait", 0.7 },
  },
  bed = {
    { "pan", 30, 29, 1.4 },
    { "say", "The old field. Dad had it circled on his map: \"good soil\"." },
    { "say", "One little bed to begin with. Mow some tall grass, dig, rake, plant, then water." },
    { "say", "(The right tool comes to hand by itself. L and R switch. The list is in my journal: Start.)" },
    { "follow" },
    { "wait", 0.7 },
  },
  wick = {
    { "pan", 39.5, 3, 2.4 },
    { "say", "I should really check out the Wick. Marguerite's note said to come once I'm settled." },
    { "say", "It's east, I think, just along the bay. (out the gap in the top fence, then follow the road)" },
    { "follow" },
    { "wait", 0.9 },
  },
  -- the same, too late in the day to find anyone in town
  wick_late = {
    { "pan", 39.5, 3, 2.4 },
    { "say", "I should really check out the Wick. It's east, I think, just along the bay." },
    { "say", "They'll be closing up by now, though. I'll go in the morning. (my bed is upstairs, A)" },
    { "follow" },
    { "wait", 0.9 },
  },
}
