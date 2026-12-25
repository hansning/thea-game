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
--   { "music", "name" }              a piece starts (assets/sounds/name.ogg); it fades when the scene ends
--   { "chapter" }                    B skips to here first, not right out of the scene
--
-- Add  go = true  to a step to start the next one at the same time (the
-- camera can pan while a line of words is showing).
-- {name} in the words becomes the hero's name (Thea or Leo).

return {
  -- The opening, "Going home" (shape by ChatGPT, words by Claude;
  -- docs/writing/opening_cinematic.md, Hans, 2026-12-24): five paintings, from the city to the lane, in the
  -- hero's own words. Then a short look at the farm, and the player walks in
  -- by themselves. About 75 seconds; B skips to the farm, and B again starts
  -- the game. The pause menu can play it again. The hero is never in the
  -- paintings, so they suit whoever is playing.
  intro = {
    { "black" },
    { "music", "going_home" },   -- assets/sounds/going_home.ogg, 98 seconds
    { "place", 39.5, -4, "down" },
    { "picture", "going_home/1_city", 22, from = { 1 }, to = { 1.05 } },
    { "fadeIn", 1.5 },
    -- (E.D.E.N. is an AI, shown by what it did and never explained: Hans, 2026-12-24)
    { "tell", "E.D.E.N. ran the trams, the lights, the heat. You'd say good morning, and it answered." },
    { "tell", "Then one evening, six years ago, it said goodbye. Every light in Port Aldery went out." },
    { "tell", "People call it the Rewind. A hundred years, gone in a night." },
    { "fadeOut", 0.7 },
    { "picture", "going_home/2_letters", 21, from = { 1.02 }, to = { 1.08, 0, 1 } },
    { "fadeIn", 0.8 },
    -- (their powered arm and brace stopped with everything else: Hans, 2026-12-24)
    { "tell", "Dad's right arm was a powered one. After the Rewind, he wrote to me left-handed." },
    { "tell", "Mum's knee brace quit the same day. Every spring they planted a few beds fewer." },
    { "tell", "She always squeezed one line in at the bottom. \"Don't you worry about us.\"" },
    { "fadeOut", 0.7 },
    -- (this one keeps still)
    { "picture", "going_home/3_last_letter", 1, from = { 1.02 }, to = { 1.02 } },
    { "fadeIn", 1 },
    { "tell", "This winter, a letter came in somebody else's handwriting." },
    { "wait", 0.6 },
    { "tell", "Mum and Dad were gone.", 1.5 },
    { "wait", 1.2 },
    { "tell", "Marguerite, from the general store. \"The house is yours, if you want it,\" she wrote." },
    { "fadeOut", 0.9 },
    { "picture", "going_home/4_road", 14, from = { 1.08, -0.8 }, to = { 1.08, 0.8 } },
    { "fadeIn", 1 },
    { "tell", "When the ice went out, I took the boat across and found a driver with a buggy." },
    { "tell", "Two days of mud and maple trees. She never once asked why I was going." },
    { "fadeOut", 0.7 },
    { "picture", "going_home/5_lane", 15, from = { 1 }, to = { 1.08 } },
    { "fadeIn", 0.8 },
    { "tell", "She let me down where our lane begins. \"You'll want to walk the last bit,\" she said." },
    { "tell", "She was right. I could smell the lake before I could see it." },
    { "fadeOut", 1 },
    { "pictureOff" },

    { "chapter" },
    { "black" },
    -- the hero comes down the lane and in through the gap in the fence (Hans,
    -- 2026-12-25), then a look at the house, so the player knows where to go.
    -- (main.lua playIntro lets go where the walk ends)
    { "look", 39.5, 1 },
    { "place", 39.5, -5, "down" },
    { "fadeIn", 1.5, go = true },
    { "walk", 39.5, 4 },
    { "wait", 0.5 },
    { "say", "Hi, Mum. Hi, Dad. I'm home." },
    { "pan", 26, 21, 3 },
    { "say", "It's a little more overgrown than I remember." },
    { "pan", 39.5, 4, 1.6 },
  },

  -- Short looks around in the first tasks (data/quests.lua "scene"): the
  -- camera shows Thea where to go next, instead of a page to read.
  shed = {
    { "pan", 25.5, 28, 1.4 },
    { "say", "Dad's garden shed. I came home with empty hands, but he kept every tool he owned under that roof." },
    { "say", "They should still be hanging on the rack. (walk in under the roof, face the rack, A)" },
    { "follow" },
    { "wait", 0.7 },
  },
  bed = {
    { "pan", 30, 29, 1.4 },
    { "say", "The old field. Dad had it circled on his map: \"good soil\"." },
    { "say", "One little bed to begin with. Mow some tall grass, broadfork the soil, rake, plant, then water." },
    { "say", "(L and R change the tool in my hand. The list is in my notebook: Start.)" },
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
