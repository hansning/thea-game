# Gemini job 3: two early tasks that are hard to finish

Read CLAUDE.md first. Work only in this folder, on the branch that's already checked out.
Don't commit, push or open anything: Claude reviews the changes and does that.
LÖVE isn't available in your sandbox, so you can't run the tests. Claude will. Read your code over with care.

**Why:** a playtest (docs/playtests/second_play.md) found two spring tasks that don't match the game.

**Part 1: the rabbit task comes too late**
- "Quiet as a rabbit" (`base.q_rabbit`, data/quests.lua) waits for Paloma's field guide (`base.q_bugs`).
  That one needs three kinds of insect, and the third is hard to find before late spring.
  The tester had already won the rabbit over with carrots, and the task still hadn't come.
- Let the rabbit task come after "Meet the Wick" (`base.q_wick`) instead. Paloma still gives it.
- Check in src/quests.lua what happens when: Paloma has both tasks waiting (one per chat, guide first),
  the rabbit is already tame when she asks, and an older save is loaded that is partway through the guide.

**Part 2: the cat isn't at the porch**
- "The barn cat" (`base.q_cat`) says she watches from the porch, but she wanders the whole farm
  (`randomSpot` in src/critters.lua). The tester found her at row 40.
- Until that task is done, she starts each morning near the porch and potters about within about 6 tiles
  of it. Afterwards she wanders as she does now. `critters.adoptRaccoon` shows how to stay near the
  farmhouse; `map.startX, map.startY` is the spot outside the door.
- Find every way she can get a new spot (a new farm, a loaded save, each morning, each new wander, the
  bell, coming home from town), and say which ones you changed and why.
- She must never start inside a wall or on water. If no spot is free nearby, use the one outside the door.
- Following Thea, the companion bell and helping with wild animals must work as they do now.
- src/critters.lua shouldn't need to know about tasks: let the game tell it, in the simplest way that
  fits how the code is laid out. A game with tasks switched off in testing mode must still work.

**Tests:** add to tests/quests.lua for part 1. For part 2, add to the test file that fits best, or a new
tests/barn_cat.lua. Run her through 5 whole days with the task unfinished and check how far from the porch
she ever gets, on the real map, then finish the task and check that she roams again. Print the farthest
distance for both. Never loosen a check to make it pass.

**Not in this job:** hats, the wardrobe, the armchair and resting, the insects, the fox, how trust or
petting works, new words or pictures, or tidying.

Add one line to CHANGELOG.md. Finish by saying what you changed and what you didn't check.
