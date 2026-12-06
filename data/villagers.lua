-- data/villagers.lua: the people of the village. Names and looks are
-- placeholders until Hans picks them. They all knew Thea's parents.
--
-- Each villager:
--   building = which village building is theirs (data/village.lua number)
--   spots    = where they stand, in tiles: column, and row counted from the
--              village's own top row (1 = its first row), so the village can
--              move down the map without these changing: "work" outside their door, "square" on the square
--   day      = their routine: { from hour, to hour, spot }. Any other time
--              they're at home, out along the road (not in the village).
--   look     = colour names from data/palette.lua (a stand-in figure until
--              ChatGPT draws them)
--   lines    = what they say, by friendship level: 1 = just met,
--              2 = friendly (after 3 chats), 3 = friends (after 8). One line a day,
--              taking turns.
-- Talking to someone the first time each day adds a friendship point.

return {
  friendly = 3,       -- friendship points to become friendly
  friends  = 8,       -- ... and friends
  speed    = 38,      -- how fast they walk (pixels a second)

  people = {
    ["base.marguerite"] = {
      name = "Marguerite", building = 1,
      about = "Keeps the general store. Knows everyone's business, kindly.",
      spots = { work = { 4.5, 6.3 }, square = { 14.5, 9.8 } },
      day = { { 8, 9, "square" }, { 9, 17, "work" }, { 17, 19, "square" } },
      look = { shirt = "lavender", trousers = "driftwood", skin = "skin", hair = "limestone" },
      lines = {
        { "You must be Thea. Oh, love, you look just like your mother.",
          "The store's open nine to five. Seeds, if you can't wait for the mail.",
          "Your dad bought the same carrot seed every spring. Said it was lucky." },
        { "There she is! How's that old farm treating you?",
          "Saved you the good packets. Don't tell the others.",
          "The raccoons have been bold this year. Scarecrows help, for a while." },
        { "Your folks would be proud of you, you know. Truly.",
          "When the market starts up again, you'll have a table. I'll see to it.",
          "Come by for tea some evening. I've photos of your parents I think you'd like." },
      },
    },
    ["base.owen"] = {
      name = "Owen", building = 2,
      about = "Runs the community hall, and the potlucks, when there are any.",
      spots = { work = { 13.5, 6.3 }, square = { 17.5, 11.6 } },
      day = { { 10, 12, "square" }, { 12, 18, "work" }, { 18, 20, "square" } },
      look = { shirt = "lake", trousers = "bark", skin = "soil_light", hair = "ink" },
      lines = {
        { "Welcome home. The hall's quiet these days, but the door's never locked to you.",
          "Folks stopped coming out after the power went funny. We'll get there.",
          "Your mum ran the seed swap here. Every March, rain or shine." },
        { "Thinking of starting the potlucks again. You'd bring something?",
          "The roof leaks over the stage. Add it to my list.",
          "Saw your fox by the road at dusk. Clever thing." },
        { "You've got people here, Thea. Don't forget it.",
          "Let's bring back the seed swap this spring. Your mum's way.",
          "The hall feels alive again when you stop by." },
      },
    },
    -- Paloma took over from the placeholder "Mei" (Hans's lore, 2026-12-06);
    -- was = the old ID, so older saves keep her friendship
    ["base.paloma"] = {
      name = "Paloma", building = 3, was = "base.mei",
      about = "Librarian and bookbinder. Rescued two suitcases of records from the city.",
      spots = { work = { 22.5, 6.3 }, square = { 13.5, 12.6 } },
      day = { { 9, 11, "square" }, { 11, 16, "work" }, { 16, 18, "square" } },
      look = { shirt = "leaf", trousers = "ink", skin = "skin_shade", hair = "ink" },
      lines = {
        { "Thea? Your father borrowed every bird book we had. Some twice.",
          "The library has no computers any more. Just paper. I like it better.",
          "Monarchs only lay their eggs on milkweed. Leave some by your fence." },
        { "I found your mother's name in the old garden journal. She wrote neatly.",
          "Fireflies flash to find each other. Each kind has its own pattern.",
          "Bumblebees nest in old mouse holes. Messy field edges are good for them." },
        { "I kept your parents' last library cards. I'd like you to have them.",
          "You notice things, like your dad did. Write them down.",
          "If you ever want to read to the kids at story time, the chair is yours." },
      },
    },
  },
}
