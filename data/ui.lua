-- data/ui.lua: how big on-screen text is, in one place.
--
-- Hans, 2026-12-10: the menus, the store and the story were far too small to
-- read on the R36 Max and on a phone. Every menu, page and the HUD use these
-- sizes (through src/hud.lua: hud.smallFont, hud.font, hud.headFont,
-- hud.titleFont), so making text bigger or smaller later is one change here.
--
-- Sizes are in the 720x720 logical screen. On the R36 one logical pixel is
-- one real pixel (about 0.1 mm); on a phone held sideways the square shrinks
-- to about half, so "small" (26) shows at about 13 points there, the
-- smallest size that's comfortable to read. Don't go below it: when words
-- don't fit, use fewer words, wrap them, or let the list scroll.

return {
  -- The game's typefaces (Hans 2026-12-14: "something whimsical"). Both are
  -- free under the SIL Open Font License (assets/fonts/OFL-*.txt, CREDITS.md).
  --   heading: Cherry Swash Bold, a storybook face with little curls, for
  --            page titles and the game's name
  --   body:    Itim, a soft rounded hand that stays easy to read even at the
  --            smallest size, for everything else
  -- If a file is missing the game falls back to LÖVE's built-in font.
  fonts = {
    heading = "assets/fonts/CherrySwash-Bold.ttf",
    body = "assets/fonts/Itim-Regular.ttf",
  },
  text = {
    small = 26,     -- the smallest text anywhere: button hints, second lines, notes
    body = 32,      -- menu rows, names, messages, dialogue
    heading = 40,   -- page and panel titles
    title = 96,     -- the game's name on the title screen
    touch = 16,     -- labels on the phone's buttons (real window pixels, not logical)
  },
  -- how long a message above the tool bar stays: at least `min` seconds,
  -- longer for long lines (about `charsPerSecond` letters a second)
  message = { min = 3, charsPerSecond = 16, extra = 1.5 },
}
