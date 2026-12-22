# Brief 05: stats, skills and the run-down farm (first small version)

Branch: `copilot/stats`. Read `docs/copilot/README.md` (rules) and `CLAUDE.md` first.
Design (agreed with Hans, 2026-12-08; seven stats since 2026-12-09): the Claude Doc "Thea: skill tree and run-down farm",
summarised in `docs/design.md` section 7. Build only the first-build part below. The barn,
the greenhouse and the other skills come in later briefs.

**Built by Claude, 2026-12-22.** The code and docs/current_state.md ("Skills and the run-down
farm") win over this brief. Left out: the porch steps (the house is one painting) and scrap
metal (tins hold $1 instead).

## Paste this into Copilot (agent mode)
> Read CLAUDE.md, docs/copilot/README.md and docs/copilot/05_stats_and_repairs.md. Build
> brief 05 exactly as written, on a new branch copilot/stats from the latest main. Follow
> every rule in the README. When done, run luajit tests/sim.lua, play-test it with love .,
> add a CHANGELOG.md line, push the branch and open a pull request into main that says what
> you tested and what you didn't.

## The idea in one paragraph
Thea has seven stats (Hans, 2026-12-09: Wits is gone; Dexterity and Observation came in):
Strength, Endurance, Dexterity (handiwork: building and mending), Intelligence (knowledge
and learning: books, recipes, how things work), Observation (noticing: plant health,
animal behaviour, tracks), Empathy and Charisma, each 0 to 10. Building and fixing need
Dexterity and Intelligence together. At New Game the player picks Thea's old city job; it sets her
starting stats. Doing farm life earns experience; each level-up gives one stat point, and
she also starts with 3 free points. The player puts points into stats on a new journal page. When a stat (or two stats together)
reaches a number, a skill unlocks by itself. The farm starts run-down: clutter to clear and
broken things to mend from Dad's fix-it list, and some repairs need a skill.

## What exists (where to hook in)
- `main.lua` `pressA()` and `findTarget()`: what Thea faces and what A does. Boxes in the
  house are sorted around line 776 (`house.sort`).
- `farm.apply(action)` in `src/farm.lua`: the one place the farm changes. Repairs and
  clearing clutter must go through it (new action types `"clear"` and `"repair"`).
- `src/journal.lua`: pages are `PAGES = { "Calendar", "Wildlife", "People", "Notes" }`;
  `journal.note(text)` adds a line to Notes.
- `src/raccoon.lua` `raccoon.newDay`: sets `raccoon.visitedTonight` (true = it won't come).
- `src/deterrents.lua` `endNight` / the "used" count: how fast a pest gets used to a kind.
- `src/market.lua` `market.buy`, `market.buyStock`: shop prices.
- `farming.dayStartHour` (data/farming.lua) and `wakeUp()` in `main.lua`.
- If PR 65 (first-spring tasks) is merged when you start: it calls `quests.event(kind, what,
  n, where)` at every job. Call `stats.event(kind, n)` from the same places. If it isn't
  merged, add `stats.event` calls at mow, loosen, rake, plant, water, harvest, craft, cook,
  sort, chop, pet, offer food, crate, net, train, chat, sell, buy, clear and repair.

## Build this

### 1. data/stats.lua (all numbers here)
```lua
return {
  stats = {   -- order = the order on the journal page; IDs are saved, never rename
    { id = "strength",  name = "Strength" },
    { id = "endurance", name = "Endurance" },
    { id = "dexterity", name = "Dexterity" },       -- handiwork: building, mending
    { id = "intelligence", name = "Intelligence" }, -- knowledge, books, how things work
    { id = "observation", name = "Observation" },   -- plant health, animal behaviour, tracks
    { id = "empathy",   name = "Empathy" },
    { id = "charisma",  name = "Charisma" },
  },
  max = 10, startPoints = 3, testingPoints = 30,
  -- Thea's old city job (picked at New Game). Each gives 5 starting points.
  -- Nothing is locked out: it's only a head start. IDs are saved, never rename.
  backgrounds = {
    { id = "base.nurse",     name = "Nurse",     start = { empathy = 2, endurance = 2, observation = 1 },
      text = "Long shifts and steady hands." },
    { id = "base.carpenter", name = "Carpenter", start = { dexterity = 2, strength = 2, intelligence = 1 },
      text = "You can fix most things with a saw and patience." },
    { id = "base.teacher",   name = "Teacher",   start = { charisma = 2, intelligence = 2, empathy = 1 },
      text = "Good with people, better with questions." },
    { id = "base.cook",      name = "Cook",      start = { endurance = 2, dexterity = 1, charisma = 1, strength = 1 },
      text = "A busy kitchen taught you to think on your feet." },
    { id = "base.engineer",  name = "Engineer",  start = { intelligence = 2, dexterity = 2, observation = 1 },
      text = "Every broken thing is a puzzle." },
    { id = "base.vet_tech",  name = "Vet tech",  start = { empathy = 2, observation = 2, strength = 1 },
      text = "Animals settle when you're near." },
    { id = "base.artist",    name = "Artist",    start = { observation = 2, dexterity = 2, charisma = 1 },
      text = "You notice what others walk past." },
  },
  -- experience per job (anything not listed = 1)
  xp = { repair = 5, tame = 10, firstSight = 3, clear = 2 },
  -- Pace (Hans, 2026-12-08): an average player maxes ALL seven stats by the end of year 5.
  -- 70 pips - 5 from the job - 3 free = 62 points from levels. A year is 4 seasons of
  -- 10 days, so 5 years = 200 days. Planning figure: ~100 experience a day.
  -- Going from level n-1 to level n costs levelBase + levelStep * n:
  -- 116, 122, 128 ... (level 7 at ~940 xp = end of the first spring;
  -- level 62 at ~18,500 xp = about day 185, late in year 5).
  levelBase = 110, levelStep = 6, maxLevel = 62,
  -- Keeps the pace fair for kids who play a lot in one day: experience after the
  -- first dailyFull in a game day counts at dailyAfter (half).
  dailyFull = 150, dailyAfter = 0.5,
  -- everyday effects (Hans, 2026-12-08: yes): Endurance = a longer energy bar,
  -- Strength = every job costs less energy
  everyday = { endurancePerPoint = 5,          -- energy bar 100 -> 150 at Endurance 10
               strengthSavePerPoint = 0.04 },  -- each job's cost x (1 - 0.04 x Strength): 40% less at 10
  skills = {
    { id = "base.clear_rubble", name = "Clear Rubble", needs = { strength = 3 },
      text = "Shift rubble piles and reset fallen fence posts." },
    { id = "base.early_riser", name = "Early Riser", needs = { endurance = 3 },
      text = "Wake at 5 instead of 6: an extra hour each day." },
    { id = "base.haggler", name = "Haggler", needs = { charisma = 3 },
      text = "Shops in town charge a little less.", discount = 0.1 },
    { id = "base.tinkerer", name = "Tinkerer", needs = { dexterity = 3 },
      text = "Fix the old hand pump, the cold frames and the porch steps." },
    { id = "base.seed_saver", name = "Seed Saver", needs = { intelligence = 3 },
      text = "Turn 1 harvested crop into 2 seed packets of it (Craft pocket)." },
    { id = "base.gentle_hands", name = "Gentle Hands", needs = { empathy = 3 },
      text = "Wild animals that trust you a little let you pet them." },
    { id = "base.keen_eye", name = "Keen Eye", needs = { observation = 3 },
      text = "See at a glance which crops are thirsty, nibbled or nearly ready." },
    { id = "base.scarecrow_whisperer", name = "Scarecrow Whisperer",
      needs = { empathy = 4, observation = 3 },
      text = "Pests take twice as long to get used to scarecrows and chimes." },
  },
}
```
Skills are never saved: they follow from the stats (`stats.has("base.tinkerer")`).

### 2. src/stats.lua
- `stats.event(kind, n)`: adds experience (`xp[kind] or 1`, times n; past `dailyFull` in a
  day it counts at `dailyAfter`; reset the day's count at wake-up), checks for level-ups,
  gives 1 point each, shows "Level 4! You have a stat point to spend (Start, Stats)."
- `stats.level()`, `stats.points`, `stats.value(id)`, `stats.add(id)` (spend a point;
  refuses above `max`), `stats.has(skillId)`.
- After every `add`, any newly unlocked skill shows a message once:
  "Dexterity 3: Tinkerer. You can fix the old pump, the cold frames and the steps."
- `stats.saveData()` / `stats.loadData(data)`: `{ xp, points, background, values = { strength = 2, ... } }`.
  Missing (an old save) = background nil, `startPoints` points, all stats 0. No save version bump.
- `stats.newGame(backgroundId)`: stats from the background's `start`, plus `startPoints`.
- Testing mode (`data/testing.lua` on): start with `testingPoints`.

### 3. New Game: pick Thea's old job
`src/title.lua` already calls `ctx.onNewGame({ hero = "thea" })`. Before that call, show one
more page: "Before the farm, Thea worked as..." with the seven backgrounds as a list (name,
its line of text, and its starting stats as pips). Up/Down picks, A confirms, B goes back.
Pass the choice on: `ctx.onNewGame({ hero = "thea", background = "base.nurse" })`, and
`startNewGame` calls `stats.newGame(opts.background)`. Same look as the title menu; no new
art. The People page of the journal can say "Thea used to be a nurse in Port Aldery."

### 4. Journal: a "Stats" page
Add "Stats" to `PAGES` (after Calendar). It shows the level, experience to the next level,
unspent points, the seven stats as rows of 10 pips, and under each stat its skills (greyed
until unlocked, with the number needed). The two-stat skill sits under both stats it needs.
Up/Down picks a stat, A adds a point (only if there are points). Use the existing journal
input jobs; no new buttons.

### 5. The run-down farm (data/repairs.lua + src/repairs.lua)
**Already built (Claude, 2026-12-09, PR 80):** `data/repairs.lua` exists with 8 fence gaps
(kind `fence_gap`, a list of `tiles` each) and the old dock (kind `dock`). Broken = not in
`farm.rebuilt` (the saved "rebuilt" list, shared with the barn and the garden shed);
`map.brokenAt(col, row)` finds one; fallen spans and the rotten dock are drawn and block
correctly; facing one gives target kind `"repair"` in `main.lua` (testing mode mends it with
A). Older saves get them all mended. So: don't make a new fence-gap list or a "repairs" save
table. Add the pump, cold frames and steps to the same file (each with `tiles`), add `skill`
and `cost` to every entry (fence gaps: Clear Rubble, 2 wood; dock: Tinkerer, 6 wood), and
make A on a `"repair"` target mend it for real with `farm.apply({ type = "rebuild", id = ... })`.
The text below is the original plan; where it disagrees, this note wins.
One data list of fixed things on the farm, each with a stable ID, a tile (counted from the
farm's top row, `map.regions.farm.first`, never a hard-typed row), a kind, and what it needs:
```lua
{ id = "base.fence_gap_1", kind = "fence_gap", col = 20, row = 1,
  skill = "base.clear_rubble", cost = { { "base.wood", 2 } } },
{ id = "base.old_pump", kind = "pump", col = 50, row = 30,
  skill = "base.tinkerer", cost = { { "base.stone", 3 }, { "base.wood", 2 } } },
{ id = "base.cold_frame_1", kind = "cold_frame", col = 8, row = 9,
  skill = "base.tinkerer", cost = { { "base.wood", 3 }, { "base.fibre", 1 } } },
{ id = "base.porch_steps", kind = "steps", col = ..., row = ...,
  skill = "base.tinkerer", cost = { { "base.wood", 4 } } },
```
(Pick real tiles by looking at the farm map; 6 fence gaps, 1 pump, 3 cold frames, 1 steps.
Use the item IDs the bag already uses for wood, stone and fibre.)

Clutter is a second list, generated once for a new game from a fixed seed so it's the same
every time: about 25 fallen boards (A: +1 wood, no skill), 10 rusty tins (A: +1 "base.scrap",
sells for $1 at the stand), 12 rubble piles (need Clear Rubble; A: +2 stone). Only on grass
tiles, never on the paths, the house, the well or the old field.

Facing a repair or clutter: the A prompt says what happens ("Mend fence (2 wood)"), or what's
missing ("Needs Clear Rubble (Strength 3)", "Needs 2 wood"). Pressing A sends
`farm.apply({ type = "repair", id = ... })` or `{ type = "clear", id = ... }`, uses energy
like mowing, and calls `stats.event("repair")` / `stats.event("clear")`. A done repair adds a
journal note ("Mended the old pump. Dad would be pleased.").

What each repair changes:
- **Fence gap:** a gap is a missing fence tile Thea can walk through. Mended = a normal
  fence. The raccoon skips a night with chance `0.08 * mended gaps` (all six = about half
  the nights): in `raccoon.newDay`, after the other checks.
- **Old pump:** while broken, A says "Rusted solid." Mended, it works exactly like the well.
- **Cold frame:** a 1-tile frame over a plot. Mended, the plot under it ignores the "frost"
  action and `seasonFit` slow-down in spring and autumn.
- **Porch steps:** looks only (broken = a gap in the steps, mended = whole).

Drawing: simple boxes with `box()` in `src/world_draw.lua` in palette colours, a broken and a
mended look each (dark broken planks vs clean wood). Clutter as small flat shapes. No new image
files; ChatGPT or Gemini paints them later.

Saved as "repairs" (`{ [repair ID] = day done }`) and "clutter" (`{ [clutter ID] = true }` for
cleared ones). Old saves: no "clutter" table and no "repairs" table means an old farm. Give
old saves the pump, cold frames and steps (broken), but mark every fence gap mended and
every clutter cleared, so an already-tidy farm doesn't turn messy.

### 6. Dad's fix-it list
The first box Thea sorts in the house also turns up "Dad's fix-it list" (a journal note,
then a "Fix-it" page in the journal listing each repair kind with its skill, cost and count
mended, e.g. "Fence gaps 2 / 6 (Clear Rubble, 2 wood each)"). Lines she can't do yet are
greyed and name the stat she needs. Until the list is found, the page doesn't show. Saved as
`fixitFound = true`.

### 7. The seven skills' effects
- **Clear Rubble, Tinkerer:** gate the repairs and rubble above.
- **Seed Saver:** a recipe in `data/recipes.lua` per crop (1 crop -> 2 of its seed item,
  `market.seedItem(cropId)`), shown in the Craft pocket only when Thea has the skill (add a
  `skill = "base.seed_saver"` field to recipes and check it where the pocket lists them).
- **Early Riser:** `wakeUp()` sets the hour to `farming.dayStartHour - 1` when Thea has it.
- **Haggler:** `market.buy` and `market.buyStock` take `discount` off, rounded to whole
  dollars, never below $1.
- **Gentle Hands:** a wild (not tame) animal with trust above 0 can be petted with A when Thea
  has no carrot to offer; each pet adds the same trust as a carrot, once per animal per day.
- **Keen Eye:** facing a crop, the note under the A hint says how it's doing: "Thirsty",
  "Nibbled by the raccoon" (a plot it ate from last night), or "Ready in about 3 hours".
  Without the skill the note stays as it is now.
- **Scarecrow Whisperer:** in `deterrents.endNight`, the "used" count goes up by 0.5 instead
  of 1 per night.
- **Everyday effects:** the energy bar's maximum is `farming.energyMax` + `endurancePerPoint`
  per Endurance point (the HUD bar grows longer to show it; make one helper
  `stats.energyMax()` and use it everywhere `farming.energyMax` is read). Every job that costs
  energy costs `cost * (1 - strengthSavePerPoint * Strength)` (one helper `stats.energyCost(n)`;
  fractions are fine).

## Files to touch
New: `data/stats.lua`, `src/stats.lua`, `data/repairs.lua`, `src/repairs.lua`.
Changed: `main.lua` (A prompts, wake hour, save/load), `src/farm.lua` (apply "repair",
"clear", cold-frame frost), `src/journal.lua` (Stats and Fix-it pages), `src/world_draw.lua`
(boxes), `src/raccoon.lua`, `src/deterrents.lua`, `src/market.lua`, `src/hud.lua` (energy max), `src/title.lua` (job page), `data/recipes.lua`,
`tests/sim.lua`, `CHANGELOG.md`.

## Limits
No new image files, no new buttons, no level-up animation, no taking points back. Nothing can
be lost: points stay until spent, and every skill can be reached. Keep `farm.apply` as the
only way the farm changes. Don't touch the barn or greenhouse (another branch is making them
enterable; their repairs are a later brief).

## tests/sim.lua: add a scenario
New game as an engineer: Intelligence 2, Dexterity 2, Observation 1, 3 free points, 25 boards on grass. Clear a board (wood +1, xp +2). Spend 1
point on Dexterity: Tinkerer unlocked; mend the pump with 3 stone and 2 wood; fill the can at it.
Fake 366 experience: level 3 (116 + 122 + 128), 3 points given. Add a pacing check: feed
100 experience a day for 200 days and print the level; it must be 60 to 62. Save and load: stats, repairs and clutter kept.
Load an old save (no "stats"): it works, fence gaps mended, pump broken.

## How to test (by playing)
1. New Game: the job page shows seven jobs; pick Carpenter. With testing mode on, open the journal (Start), Stats page, put 1 into Strength (Carpenter starts at 2);
   a message says Clear Rubble unlocked. Walk to a rubble pile, A, get stone.
2. Sort a box in the house: Dad's fix-it list appears in the journal.
3. Put points into Dexterity until 3, mend the pump, a cold frame and the steps; check the Fix-it page counts.
4. Mend all six fence gaps; sleep a few nights; the raccoon should skip some.
5. Testing off: play a morning of mowing and planting; the first level-up should come in the
   first day.
6. `luajit tests/sim.lua` passes. Say in the PR what you tested and what you didn't.
