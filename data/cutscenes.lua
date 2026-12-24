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
  -- The opening, "Going home" (written with ChatGPT; docs/writing/opening_cinematic.md,
  -- Hans, 2026-12-24): five paintings, from the city to the lane, in the
  -- hero's own words. Then a short look at the farm, and the player walks in
  -- by themselves. About 75 seconds; B skips to the farm, and B again starts
  -- the game. The pause menu can play it again. The hero is never in the
  -- paintings, so they suit whoever is playing.
  intro = {
    { "black" },
    { "place", 39.5, -4, "down" },
    { "picture", "going_home/1_city", 15, from = { 1 }, to = { 1.05 } },
    { "fadeIn", 1.5 },
    { "tell", "It's been six years since the Silence. Six years without electricity." },
    { "tell", "We learned to get by in the city. But it never got much easier." },
    { "fadeOut", 0.7 },
    { "picture", "going_home/2_letters", 14, from = { 1.02 }, to = { 1.08, 0, 1 } },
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
    -- the house first, so the player knows where it is, then up the lane to the
    -- gap in the fence, where the hero is standing (main.lua playIntro lets go there)
    { "look", 26, 21 },
    { "place", 39.5, 4, "down" },
    { "fadeIn", 1.5, go = true },
    { "wait", 0.8 },
    { "pan", 39.5, 4, 3 },
    { "say", "Well... here I am. It's a little more overgrown than I remember." },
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
