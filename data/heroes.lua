-- data/heroes.lua: who comes home to the farm. The player picks at New Game
-- (src/title.lua); the save keeps the choice as "hero" (old saves = "thea").
-- Hans (2026-12-08): the same story either way, each with a fixed name.
-- Change a name here and every line that says {name} follows.
--
--   name    what people call them
--   they    pronouns for story lines: {they}, {them}, {their}
--   walk, work   their painted sheets in everyday clothes (data/painted.lua), one for both now
--   size    how big the pictures are drawn (1 = as painted). Hans, 2026-12-14:
--           she was taller than the doors (about 46 screen units to a door's 31);
--           0.66 (Hans's pick) makes her about 30, a little shorter than the door.
--           Leo is slightly taller, as in the look Hans picked (2026-12-22): 0.71, about
--           the door's height. The pages that show them big use the same difference.
return {
  thea = { name = "Thea", they = "she", them = "her", their = "her",
           walk = "base.look_thea_everyday", work = "base.look_thea_everyday",
           size = 0.66 },
  -- (Leo was called Theo until 2026-12-21. The ID and sheet names stay "theo", so old saves work.)
  theo = { name = "Leo",  they = "he", them = "him", their = "his",
           walk = "base.look_theo_everyday", work = "base.look_theo_everyday",
           size = 0.71 },
}
