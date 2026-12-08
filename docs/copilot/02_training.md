# Brief 02: training tame animals (first small version)

Branch: `copilot/training`. Read `docs/copilot/README.md` (rules) and `CLAUDE.md` first.
Background: `docs/scope.md` "Animal behaviour and training" (the long vision: repetition,
reinforcement and assigned tasks, not just experience points; animals stay a bit
unpredictable). Build only the small version below.

## What exists
`src/critters.lua` + `data/animals.lua`: wild animals gain trust from carrots and become
`tame`. Tame ones have a farm job: the cottontail grazes (`job = { kind = "graze",
tiles = 2 }`, `critters.morningJobs`), the red fox guards at night (`job = { kind = "guard",
chance = 0.5 }`, `critters.nightGuard`). Facing an animal is handled in `main.lua`
(`findTarget()` around line 323, `pressA()`). Saved per animal ID by
`critters.saveData` / `critters.loadData`.

## Goal (smallest version that works)
**Lessons by repetition.** Once a day, Thea can give each tame animal with a job one lesson:
face it, the A prompt says "Practise (carrot)", pressing A uses one carrot
(`farm.carrots`) and adds 1 to its `lessons`. Every `lessonsPerLevel` lessons it gains a
`skill` level, up to `maxSkill`. A second lesson the same day just gets a friendly
"It's had enough practice for today."
- The barn cat has no job, so A keeps petting her as today.

**Skill makes the job better (data only).** Each job reads its numbers from a small
per-level list in `data/animals.lua`, for example:
```lua
job = { kind = "graze", tiles = { 2, 3, 4, 5 } },          -- by skill 0..3
job = { kind = "guard", chance = { 0.5, 0.6, 0.7, 0.8 } },
training = { lessonsPerLevel = 3, maxSkill = 3, treat = "carrot",
             skipChance = 0.1 },   -- some mornings it just doesn't feel like it
```
Write one helper `critters.jobValue(a, field)` that returns the number for its current
skill (and still works if a field is a plain number, so add-on animals don't break).
`skipChance` keeps them a little unpredictable: on a skipped day the job simply doesn't
happen and the morning news says so kindly ("Your cottontail lazed in the sun today.").

**Show it.** The journal's Wildlife page (`src/journal.lua`, `wildlifePage()`) shows
"Training: 2 / 3" (or stars) for tame animals with a job. A short message when a level is
reached: "Your cottontail has got the hang of it!"

## Saved data
Add `skill`, `lessons` and `lastLesson` (day number) to each animal's entry in
`critters.saveData`; default to 0 / 0 / nil in `loadData`. No `save.VERSION` bump.

## Files to touch
`data/animals.lua`, `src/critters.lua`, `main.lua` (prompt and A press only),
`src/journal.lua`, `tests/sim.lua` (add a scenario: tame the cottontail, give 3 lessons on
3 days, check skill = 1 and it mows 3 tiles next morning; check the save round-trip),
`CHANGELOG.md`.

## Limits
No new art, no new menus, no new buttons. Nothing gets hurt; no fail state (a skipped day
is the worst case). Keep `farm.apply` as the only way jobs change the farm.

## How to test
1. With testing mode on (data/testing.lua), tame the cottontail, give a lesson, sleep,
   repeat until the journal shows a level, check the morning mows more grass.
2. Try two lessons in one day; try with no carrots (prompt should say you need one).
3. Save, quit, load: skill kept. An old save (before this change) still loads.
4. `luajit tests/sim.lua` passes.

## Not in this job (scope creep)
Assigning animals to a chosen spot or crop, new jobs or new trainable animals, energy or
mood stats, skills for Thea, combat commands. List ideas in the PR instead.
