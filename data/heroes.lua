-- data/heroes.lua: who comes home to the farm. The player picks at New Game
-- (src/title.lua); the save keeps the choice as "hero" (old saves = "thea").
-- Hans (2026-12-08): the same story either way, each with a fixed name.
-- Change a name here and every line that says {name} follows.
--
--   name    what people call them
--   they    pronouns for story lines: {they}, {them}, {their}
--   walk, work, water   their painted sheets (data/painted.lua), all made
--           in Canva in the same style and size (art_raw/thea_*, art_raw/theo_*)
return {
  thea = { name = "Thea", they = "she", them = "her", their = "her",
           walk = "base.thea_chibi_walk", work = "base.thea_work", water = "base.thea_chibi_water" },
  theo = { name = "Theo", they = "he", them = "him", their = "his",
           walk = "base.theo_walk", work = "base.theo_work", water = "base.theo_water" },
}
