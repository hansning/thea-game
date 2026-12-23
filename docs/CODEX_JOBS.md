# Big jobs for ChatGPT (Codex)

Hans wants the usage-heavy work done by ChatGPT, so Claude can stay light (2026-12-21).
**On hold (Hans, 2026-12-23):** ChatGPT is out of usage and out of the loop for now. Jobs 32 to 35 were the last; no new ones yet.
When Hans says "do the next job", take the first job below that isn't marked done. Read
CLAUDE.md first, then only the parts of docs/current_state.md the job needs.

## Rules for every job
- One job, one branch (`codex/<short-name>`), one pull request into `main` (art verdicts go
  into `art-review`, see AGENTS.md). Never merge: Hans decides.
- Keep it to the job. Note other ideas in the pull request instead of building them.
- Run every file in tests/ with LuaJIT or Lua 5.1 and say in the pull request what passed,
  what failed and what you did not check. Never loosen a check just to make it pass.
- If you can run the game, attach 720x720 screenshots of what changed.
- Start from the newest `main`. If the job before yours is still waiting to be merged and
  yours needs it, start from that branch instead and say so at the top of the pull request.
- You don't paint (Hans). Use simple stand-ins and list the pictures needed.
- Tick the job off here in the same pull request, and add one line to CHANGELOG.md.

## Jobs, in order
6. [x] **Custom main character** (done by Claude, 2026-12-21; docs/current_state.md, "The hero").
1. [ ] **Judge the newest art batch.** Follow AGENTS.md exactly. Repeat whenever there is a
   folder in `review/` on `art-review` without a verdicts.csv.
2. [x] (#135, 2026-12-21) **Mend the three old farmhouse checks in tests/sim.lua**: "three bedrooms", "an inner
   wall between two bedrooms" and "the house starts full of boxes (2)". They fail on `main`
   too. The farmhouse was made smaller on 2026-12-15 (docs/current_state.md, Roof lift-off).
   Work out for each whether the game or the check is out of date, and say why.
3. [x] (2026-12-21) **Play through the new wildlife and look for bugs**: all four wild places, the goose, the
   cat's fight, lasso, nap, carrots, the bell, saving and loading in the middle of each, and
   the journal's animal page with four animals. Fix clear bugs, each with a test.
4. [x] (2026-12-21) **Speed check for the R36** (1 GB RAM, slow chip): use tools/r36/estimate.sh and
   tools/art_stress on the farm, the town and North Woods. Fix the biggest cost only, and
   give numbers before and after.
5. [ ] **Review Claude's open pull requests** when Hans asks: bugs first, taste last.
7. [x] **Companions that grow up, then grow grand** (2026-12-22). Stand-ins until the sheets arrive.
8. [x] **Paint things a new colour**, starting with the old pump (Hans, 2026-12-22). Brief below.
9. [x] **Chickens in three breeds**, sharing the hero's recolour tool (Hans, 2026-12-22). Brief below.
10. [x] **Companion planting**, a few real pairings (Hans, 2026-12-22). Brief below.
11. [x] **Paint more things**: the mailbox, farm stand and shed door (Hans's to-do list, 2026-12-22). Brief below.
12. [x] **Hold Y to run** (Hans, 2026-12-08). Brief below.
13. [x] **Leave a plant for seed** (Hans, 2026-12-10). Brief below.
14. [x] **Play the first spring for real**, with testing mode off (2026-12-22). Brief below.
15. [x] **Make room in main.lua** (2026-12-22). Brief below.
16. [x] **A compost pile** for produce that went off (2026-12-22). Brief below.
17. [x] **Trellises** for tomatoes and snow peas (2026-12-22). Brief below.
18. [x] **Finish the first spring**: play on to the Spring Supper with testing mode off (2026-12-22). Brief below.
19. [x] **A cold cellar** to keep produce fresh longer (2026-12-22). Brief below.
20. [x] **People bring back what they grew** from her seedlings (2026-12-22). Brief below.
21. [x] (started by ChatGPT, finished by Claude) **A little more speed** on the farm and in the house (2026-12-22). Brief below.
22. [x] **Soil that remembers**: changing crops keeps a bed lively (2026-12-22). Brief below.
23. [x] **Two garden pests and their helpers** (2026-12-22). Brief below.
24. [x] **Play a whole year** and report (2026-12-22). See docs/playtests/first_year.md.
25. [x] **The village notice board**: one neighbour's request a week (2026-12-22). Brief below.
26. [x] **Fallen leaves and puddles** (2026-12-22). Brief below.
27. [x] **Stepping stones, garden edging and a birdhouse** (2026-12-22). Brief below.
28. [x] **Old farms still open**: try every save version, and send plot numbers, not plots (2026-12-23). Brief below.
29. [x] **Insect netting** over a bed (2026-12-23). Brief below.
30. [x] **Winter chores** around the farm (2026-12-23). Brief below.
31. [x] **Slugs and a toad** after rain (2026-12-23). Brief below.
32. [x] **Play the first spring and a winter again** on the bigger farm, and report (2026-12-23). Brief below.
33. [x] **What can I still plant?** A page in the journal (2026-12-23). Brief below.
34. [x] **A farm job for the barn cat and the raccoon** (2026-12-23). Brief below.
35. [x] **Draw a covered garden faster** (2026-12-23). Brief below.

New game features only go on this list when Hans picks them.

Jobs 6 to 13 were his. He asked Claude to
find 14 to 35 (2026-12-22 and 23): they come from plans and notes already in the repo, and he can strike any out.

## Job 7 brief: companions that grow up, then grow grand

**Hans's idea:** animals might start as babies and grow into adults, and some exaggerated
"evolutions" would be fun. Everything below marked (proposed) is Claude's suggestion, so
keep it easy to change in data/.

**The three stages**

| Stage | Reached at (proposed) | What the player sees |
| --- | --- | --- |
| Young | the start | A small baby: big head, short legs |
| Grown | combat level 5 | The animal as it is now |
| Grand | level 20 and five hearts | A playful, exaggerated version of the same animal |

**What to build (smallest version)**
- The four companions only: barn cat, cottontail, red fox and rescued raccoon. Wild animals,
  geese and the night raider stay as they are.
- One small file, src/stages.lua, that works the stage out from src/growth.lua (level) and
  src/bond.lua (hearts). Put the stage names, levels and hearts in data/companion_skills.lua.
- The rescued raccoon was caught as an adult, so it starts at Grown (proposed). The other
  three start Young.
- Looks only. Levels already give strength and stamina, so a stage adds no fighting power, and
  no move, farm job or lesson gets locked. That keeps the 30-level balance as it is.
- When an animal is ready, Thea notices the next time she pets it: a short glow, the new
  shape, and one line of hers. Nothing changes in the middle of a fight.
- **The player chooses.** Grand is offered, never forced, and the bell menu can switch a Grand
  animal back to its Grown look at any time.
- The journal's animal page shows the stage and a gentle hint about the next one.

**Saves:** store the stage each animal has reached and the look the player chose, by animal ID.
Saves are at version 6 today: check `main`, take the next number and write the migration. An
animal in an older save that is already past a level must never shrink back: start it at the
stage it has earned, with Grand still waiting to be accepted.

**Keep it ours and keep it gentle**
- Nothing from Pokémon or any other game: no borrowed names, shapes, stones or evolution
  screens. In the game, say "grown up" and "grand", not "evolved".
- Start from something true about the real animal and stretch it. Ideas (proposed; Hans picks):
  - Barn cat: a mane as round as a hay bale, with straw caught in it.
  - Cottontail: ears as tall as Thea, with clover growing along its back.
  - Red fox: one tail bigger than its body, the colours of autumn maples. Never several tails.
  - Rescued raccoon: a cloak of leaves, and a striped tail as thick as a log.
- A Young animal can still go on the trail. It tumbles and plays, and it tires and goes home
  like the others. It is never shown hurt.

**Pictures:** you don't paint (Hans). Build with stand-ins: the current picture drawn at about
0.7 size for Young and 1.35 for Grand (sprites.drawPainted takes a scale; the cat and fox still
use the old critters.png). The game must use a real painting as soon as one is packed, and
fall back to the stand-in when it is missing. Only the picture grows: feet, collision and the
lasso reach stay the same. Check that a Grand animal doesn't hide Thea or the fight bars.

**Paintings needed** (for the trained Thea style on Hans's Mac; Claude queues these, not you)

| Animal | Young | Grown | Grand |
| --- | --- | --- | --- |
| Barn cat | kitten | needed (still old pixel art) | needed |
| Cottontail | baby rabbit | have it | needed |
| Red fox | fox kit | needed (still old pixel art) | needed |
| Raccoon | not needed | have it | needed |

That is nine new sheets. Each follows the cottontail's: facing us and facing away, with two
walking pictures and one sitting. Young and Grown use 48x48 frames, Grand up to 96x96, with the
feet at the same spot. Try one Grand animal first, so Hans can see the idea before the rest.

**Tests:** every stage change, one-level-early and one-heart-early cases, choosing and undoing
Grand, an old save with a level 20 animal, a nickname and a rare coat surviving each change,
and no stage change during a fight. Run every other test file too.

**Not in this job:** breeding, baby animals in the wild, new species, new moves, extra power
from stages, or branching forms. Note ideas in the pull request.

## Job 8 brief: paint things a new colour

**Hans's idea:** Thea can paint things on the farm, such as the green pump red. Details marked
(proposed) are Claude's suggestions: keep them easy to change in data/.

**What to build (smallest version)**
- One thing to paint: Dad's old pump (`base.old_pump` in data/repairs.lua), once it's mended.
  A broken pump can't be painted: Thea says it needs fixing first.
- Four colours (proposed): red, green, blue and yellow. Each is three shades from
  data/palette.lua (top, left and right side of a box), listed in a new data/paints.lua with a
  stable ID. Green is the colour it has now. Add no new palette colours.
- Paint tins sold at the hardware store (data/hardware.lua). One tin does one coat, and the
  brush comes with it (proposed).
- Choosing a tin in the backpack puts it in her hand, the way crafted things wait to be set
  down (state.placing). Facing the pump, A then paints it, with one gentle line from the hero.
  With no tin in hand, A still fills the watering can. B puts the tin away.
- The pump is drawn from boxes in src/yard_draw.lua (`pump_mended`) and baked once. Pass it the
  chosen shades and put the colour in the baked picture's name, so it is drawn again only when
  the colour changes. Paint the body and spout, not the stone base or the wooden handle.

**Rules and saves**
- Painting goes through farm.apply as one small message, like every other farm change (it is
  what makes two-player possible later).
- Save the colour by object ID, so the mailbox and shed door can join later. Job 7 (#168) takes
  save version 10, so take 11. Older saves show the green pump.

**Tests:** paint and repaint, a broken pump, no tin left, the can still filling, the same colour
twice (no tin wasted), save and load, and an older save. Check in the game that a painted pump
keeps its shading and is not baked again every frame.

**Not in this job:** other objects, whole buildings, mixing colours or free drawing.

## Job 9 brief: chickens in three breeds

**Hans's idea:** different types of animals (dogs, chickens, cats, cows), perhaps made the same
way as painting. Start with chickens: one body, three coats, one trait each. The breeds and
numbers are Claude's suggestions (proposed), so list them all in one new file, data/breeds.lua.

| Breed | Coat | Trait (proposed) |
| --- | --- | --- |
| Chantecler (Canadian) | white, tiny comb | keeps laying in winter |
| Leghorn | white, big floppy red comb | lays the most |
| Ameraucana | wheaten or blue-grey, fluffy cheeks | blue eggs, worth a little more |

Facts and sources for the Leghorn and Ameraucana are in research/farm_animals.lua. Add the
Chantecler there first, with a source (docs/DATA_GUIDE.md).

**Part 1: one shared recolour tool**
- src/wardrobe.lua already recolours marked parts of a painting: a mask picture says which
  pixels are hair or skin, and each keeps its light and shade. Move that part (partsOf and
  tint) into a small src/recolour.lua that takes any sheet, any marked parts and a colour for
  each. The hero must look exactly the same afterwards: compare every pixel in a test.
- Keep one recoloured picture for each breed on the farm, made once, never one for each hen.
  The painted sheet for hens doesn't exist yet, so the tool must also be happy without it.

**Part 2: the hens**
- A coop, crafted and set down the way the beehive is (src/bees.lua and its lines in main.lua
  are the pattern). One coop, up to four hens (proposed).
- Hens come by mail order, like the bees, and the player picks the breed.
- They wander near the coop by day and go in at sunset. Give them simple walking, not the
  wild animals' senses. Keep it cheap: four hens must not slow the R36 (tools/r36/estimate.sh).
- Each morning there may be eggs to collect at the coop (A). Eggs are goods in data/market.lua,
  like honey, and sell at the farm stand. Blue eggs are their own item.
- They find their own food (proposed). No harsh fail states: a hen that isn't visited just
  waits, and nothing ever harms one. The fox and raccoon leave them alone for now.
- The journal's Animals page gets a short entry for each breed Thea keeps.
- Save the coop, the hens (each with its own ID and breed ID) and the waiting eggs. Take the
  next save number after job 8. Older saves simply have no coop.

**Pictures needed** (for the trained Thea style; not you): one hen sheet laid out like the
cottontail's (three poses, facing us and facing away, 48x48 frames) with a plain pale body so it
takes any coat, its mask (body, comb and wattles, legs), and the coop. The Chantecler's tiny comb and the
Ameraucana's cheeks need their own small heads later. Until then draw a simple hen from palette
colours, with a different coat and comb for each breed.

**Tests:** the pixel check on the hero, laying across a whole year for each breed, winter,
collecting and selling both egg colours, a full coop, moving the coop, bedtime, and save and
load. Run tests/hero.lua and every other file too.

**Not in this job:** chicks or breeding, feed, illness, predators, dogs, cats, cows, or paying
someone to look after them. Note ideas in the pull request.

## Job 10 brief: companion planting

**Hans's idea:** crops that help each other when they grow side by side, true to real farming.
Pairings come from research. Numbers and wording marked (proposed) are Claude's suggestions:
keep them easy to change in data/.

**What's there now:** data/crops.lua has a `friends` list on every crop, but nothing uses it and
several pairs have no source. Replace it with one table, data/good_neighbours.lua (companions already means animals), so there is only one
list to trust, and take `friends` out of data/crops.lua. Read "Crops" in docs/current_state.md first.

**The pairings (all of them use crops already in the game)**

| Helped | By | Why (for the journal) | Source |
| --- | --- | --- | --- |
| Carrot | Onion | fewer carrot flies | Uvah and Coaker 1984 |
| Onion | Carrot | fewer thrips | Uvah and Coaker 1984 |
| Cauliflower | Onion | fewer cabbageworms (shown on broccoli and cabbage, its close relatives) | UMN Extension |
| Green beans | Corn | a stalk to climb | USDA library |
| Corn | Squash | big leaves shade the soil and keep it moist | USDA library |

- Uvah and Coaker, Entomologia Experimentalis et Applicata 36, 159-167:
  https://agris.fao.org/search/en/records/65deb2ea0f3e94b9e5d08c14
- UMN Extension, Companion planting in home gardens:
  https://extension.umn.edu/planting-and-growing-guides/companion-planting-home-gardens
- USDA National Agricultural Library, The Three Sisters:
  https://www.nal.usda.gov/collections/stories/three-sisters

Put the sources in research/crops.lua (docs/DATA_GUIDE.md). Don't add pairs without one. The
UMN page also says green onions against flea beetles don't hold up, so leave bok choy out.

**What to build (smallest version)**
- A helped crop gives one more when picked (proposed), never more than one, however many
  friends it has. It goes in farm.yield, beside the bees' bonus. "Pick x4" then shows it.
- Friends touch on one of the four sides. Check each morning: if a friend is growing next door,
  the plant remembers it (`helped` on the plot) until it's pulled up. So picking the onions first
  never costs the carrots their bonus. A crop picked again and again keeps it.
- **You can see it:** a helped plant has one tiny ladybug or hoverfly on it, drawn from palette
  colours, only for plots on screen. Facing it, the hero says why, once in a while: "The onions
  are keeping the carrot flies away."
- **Before planting:** with seeds in hand, facing a spot beside a friend, the note says so:
  "Carrots would like it here, next to the onions."
- The journal's Garden page lists a crop's friends and the reason, once both have been found.
- **It's a skill.** Hans decided on 2026-12-09 that companion planting comes as a skill
  (docs/design.md). Add a ninth to data/stats.lua: Good Neighbours, needs observation 2 and
  intelligence 2 (proposed). Without it nothing changes. In testing mode it's already known,
  so Hans can try it straight away.

**Keep it kind:** friends only ever help. No bad neighbours, no insect damage and no penalty for
planting alone.

**The Three Sisters:** corn, beans and squash together come from Indigenous farmers, among
them the Haudenosaunee. Don't use the name or make up a story about it in the game. Suggest one
short, respectful journal line with that credit in the pull request, for Hans to decide.

**Saves:** `helped` is a new field on a plot. Take the next save number (13 if `main` is still at
12). Older saves simply have nobody helped until the next morning.

**Tests:** each pairing helps only the crop in the Helped column, a corner touch that doesn't count, two friends giving
only one extra, picking the friend first, replanting (the help is forgotten), with and without the
skill, squash beside corn still getting its bees bonus, and save and load. Check with
tools/r36/estimate.sh that a full garden is no slower.

**Not in this job:** insect pests, crop rotation, new crops, trap crops, marigolds or nasturtiums,
or beans climbing the corn on screen. Note ideas in the pull request.

## Jobs 11 to 13: do them in order, one pull request each

Each may start from the branch before it if that one isn't merged yet. Say so at the top of the
pull request. Things marked (proposed) are Claude's suggestions: keep them easy to change in data/.

**New since your last job:** src/stills.lua (#178) keeps things that stay put as pictures and draws
them in groups. They're made again when farm.version goes up, so every change to how something
on the farm looks must raise it, even if no ground changes. In a drawing function it records, use
sprites.drawPainted or stills.sprite, never love.graphics.draw. Read the top of that file first.

## Job 11 brief: paint more things

**What's there now:** four tins, the "paint" action and colours saved by object ID, for the mended
pump only (data/paints.lua, src/farm.lua, main.lua). The pump is still boxes, though it has a painting
(pump_mended in outdoor.png).

**What to build (smallest version)**
- The mailbox, the farm stand and the garden shed's door take the same four tins, the same way:
  hold a tin, face it, A. The shed only once Thea has cleared it.
- Give each a stable ID and list what can be painted in data/paints.lua, with no special cases
  in main.lua. Unpainted things keep the colours they have now.
- Recolour with src/recolour.lua and a small mask per picture, as the hens do. Only the painted wood
  or metal changes: not posts, produce, shingles, handles or shadows. Make masks with a script
  in tools/ that picks out colours or areas. Don't redraw any picture.
- Move the mended pump to its painting with the same tool. A pump already painted keeps its colour.
- Make each coloured picture once, when it's first needed, never per frame.
- With a tin in hand, facing the mailbox or stand paints it. Otherwise A does what it does today.

**Saves:** colours are already saved by ID, so this may need no new version. Check an older save
with a red pump.

**Tests:** each thing in each colour, the same colour twice, an empty tin, the shed before and after it's
cleared, the mailbox and stand still working with no tin, save and load, and the pump from an older save.
Attach a screenshot with all four painted.

**Not in this job:** houses, the barn, fences, villagers' things, new colours or free drawing.

## Job 12 brief: hold Y to run

Follow docs/copilot/06_running.md, with these changes, because the game moved on:
- **Buttons:** L2 is now the wider view, so leave it alone. Y becomes `run`. The world speed job stays one
  button that steps through the speeds as it does today, and moves to R2 ("triggerright") (proposed).
  The keyboard's V stays as it is, and Shift runs.
- src/input.lua already reads L2 and R2 as presses, so skip that part. Run needs a held button,
  and Y works for that.
- **Phones already run** (data/touch.lua runSpeed, and main.lua near `running`). Use one running rule for
  both, with one speed in data/, so a phone costs energy too.
- Y also starts a new farm on the journal's calendar page. Check that holding it to run never does that.
- Energy goes through stats.energyCost. Testing mode has free energy, so test with it off as well.
- No running while carrying a crate, using a push tool or in a cutscene, a fight or the canoe.
- If #179 (the painted raincoat, src/player.lua) isn't in `main` yet, say so in the pull request.
- Update the button hints, Options and help that mention Y.

**Tests:** the ones in the old brief, plus: a phone and a pad run at the same speed, Y on the calendar
page, and R2 changing world time without changing how fast she walks or runs.

## Job 13 brief: leave a plant for seed

**Hans's idea:** seed farming at market-garden scale, a small step at a time (docs/design.md, search
"seed farming"). His pollination rule: beans, peas, tomatoes and peppers pollinate themselves.
Squash, corn and brassicas cross with their relatives, so they wait for a later step.

**What's there now:** the Seed Saver skill lets Thea turn one picked crop into two seeds
(data/recipes.lua). Keep that.

**What to build (smallest version)**
- For green beans, snow peas, tomatoes and peppers only. With Seed Saver, facing a ready plant shows
  B "Save seed". Thea ties a ribbon on it: a tiny stand-in mark, added to src/garden_marks.lua.
- The plant then stays unpicked for three mornings (proposed) while its seed ripens. After that, A
  "Gather seed" gives six of its seeds (proposed) and the plant is done.
- Before that, A still picks it as food as usual and takes the ribbon off, so it's never a trap.
- It's always the player's choice: a ripe crop never goes to seed by itself.
- Weeds first, then a ribbon, when B could do both. Animals in reach come before either.
- Hints are in the hero's own voice, remembering Mum's seed envelopes.
- The journal's Garden page says how each of the four is saved: beans and peas dry in the pod,
  tomatoes and peppers go fully ripe. Put the source in research/crops.lua.
- A frost still takes tender plants and the raccoon still takes crops, ribbon or not.

**Saves:** a new field on the plot, so take the next number after `main`'s and write a migration.

**Tests:** with and without the skill, all four crops, a crop that isn't on the list, picking early, frost, the
raccoon, weeds and a ribbon together, a Good Neighbours plant, save and load halfway, and that a farm
full of ribbons is no slower (tools/r36/estimate.sh).

**Not in this job:** selling seed, mixed or odd seed, squash, corn, brassicas, coriander, or crops
that bolt by themselves.

## Jobs 14 to 17: do them in order, one pull request each

Each may start from the branch before it if that one isn't merged yet. Say so at the top of the pull
request. Things marked (proposed) are Claude's suggestions: keep them easy to change in data/. Take the
next save number after `main`'s if a job needs one. Crop pictures are drawn in groups: read the top of
src/stills.lua before you change how anything on the farm looks.

## Job 14 brief: play the first spring for real

**Why:** Hans always plays in testing mode: fast crops, free energy, $5,000, every tool and a planted
garden. Nobody has checked lately that a real new game works and feels fair.

**What to do**
- Set testing.on to false in your own copy only. Never commit that change.
- Play the ten days of spring from New Game with scripted button presses, not by calling the
  farm's functions directly. Do one careful player and one who forgets to water and sleeps late.
- Follow the 12 tasks (data/quests.lua). Can each one be finished without testing's extras? Note the day.
- Each day, write down money, energy left at bedtime, what was picked and sold, crops lost, skill
  points and hours with nothing useful to do.
- Try the newest things too: running, weeds, good neighbours, saving seed, hens and paint. How early
  can a real player reach each one?
- Save, close and load on days 1, 5 and 10.
- Fix only clear bugs, each with a test: a task that can't finish, a crash, a wrong hint.
  **Don't change prices, energy, growth or skill numbers.**

**Hand in:** docs/playtests/first_spring.md, one page: a table of the days, the three things that felt
worst, and for each one number to change, with its file. Hans decides on those.

## Job 15 brief: make room in main.lua

**Why:** main.lua is over 3,400 lines and close to Lua's limit of 200 local names in one file. When it
goes over, the game won't start. New jobs already work around it.

**What to do**
- Move whole, self-contained parts into src/ files, one part per commit. Good first ones: what Thea is
  facing (findTarget), the A and B buttons (pressA, pressB) and waking up (wakeUp).
- Keep names, comments and behaviour exactly as they are. No renaming, restyling or new features.
- Shared things go through one small table that main.lua fills in, as menuContext does now. No new
  global names.
- Stop once main.lua has at least 60 local names to spare. It doesn't have to be perfect.

**Tests:** every file in tests/, plus a scripted run before and after with the same button presses: a day on
the farm, shops, sleep, save and load, the area map and a fight. The two end saves must match.
Add a small test that counts main.lua's top-level locals and fails above 170.

**Clashes:** other work also edits main.lua. Start from the newest `main`, finish in one go, and say in
the pull request that it should be merged soon.

## Job 16 brief: a compost pile

**What's there now:** produce that goes off already becomes "Compost scraps" in the bag, "saved for a
compost pile". Nothing uses them yet (data/items.lua, src/freshness.lua, docs/design.md 5a, phase 2).

**What to build (smallest version)**
- One compost bin, crafted from wood (proposed: 6) and set down like the coop. It can be moved when empty.
- A adds scraps and straw together: 4 scraps and 2 fibre fill it (proposed). The note says what's missing.
- It's ready after five mornings (proposed; winter mornings don't count). Then A takes 4 finished compost.
- Finished compost is a new item. Don't rename base.compost, which older saves hold as scraps.
- Spread it on a loosened or raked tile with no crop: the next crop there grows a quarter faster (proposed).
  It never makes a crop bigger, so it doesn't compete with good neighbours and bees. One crop uses it up.
- You can see it: the bin looks empty, full or ready, and a composted tile is a little darker.
  Simple stand-ins in palette colours. List the pictures needed.
- Too few scraps shouldn't stop anyone: weeds she pulls give one scrap each too (proposed).

**Real facts, for the journal:** a well-kept pile in warm weather is ready in two to four months, and one
left alone can take a year or more. It helps sandy soil hold water and nutrients, and heavy soil drain.
Source: https://extension.umn.edu/managing-soil-and-nutrients/composting-home-gardens
(put it in research/crops.lua).

**Tests:** filling in parts, too few scraps, each morning, winter, a full bag, moving it empty and full,
using it up on one crop, a repeat crop, save and load halfway, and an older save with scraps in the bag.

**Not in this job:** smells, animals raiding it, turning it, worms, several bins, selling compost,
or a cold cellar.

## Job 17 brief: trellises

**What's there now:** tomatoes and snow peas are marked `trellis = true` in data/crops.lua and the journal
says they like something to climb. There is no trellis. The price formula already pays a little extra for
the work of one (data/market.lua `care`).

**What to build (smallest version)**
- A trellis, crafted from 2 wood and 1 fibre (proposed), set on a tile before planting or while the
  crop is still a sprout. It stays when the crop is done and can be picked up from an empty tile.
- A tomato or snow pea on a trellis gives one more at each picking (proposed).
- Without one they grow exactly as they do today. No penalty: **don't lower any yield.**
- With a good neighbour and a trellis both count, so check that the pick label is right.
- Anything else planted there simply grows as usual. Squash vines don't creep into it.
- With seeds in hand, facing a trellis: "The peas would love this." Facing a tomato or pea with no
  trellis, with one in the bag, the note suggests it.
- It's drawn behind the plant in the same group, as a simple stand-in on the marks sheet or
  another small sheet in the shared picture. Check there's room first (data/painted.lua "shared").
- Take the prices as they are. Say in the pull request what a tomato plant now earns
  against one without a trellis.

**Real facts, for the journal:** many peas need something to climb, and vining tomatoes sprawl along the
ground without support. Held up, their fruit is cleaner and less likely to rot.
Source: https://extension.umn.edu/planting-and-growing-guides/trellises-and-cages (put it in research/crops.lua).

**Tests:** both crops with and without one, a crop that doesn't climb, setting it too late, picking it up,
picking several times, a frost, the raccoon, a good neighbour, a ribbon for seed, a cold frame or tunnel
on the same tile, the push seeder, save and load, and tools/r36/estimate.sh with a garden full of them.

**Not in this job:** beans climbing corn, tall corn, corn blocks, bolting, stakes and cages, or trellised squash.

## Jobs 18 to 21: do them in order, one pull request each

Start from the newest `main` once jobs 14 to 17 are merged. If a job needs the one before it, branch
from that one and say so. Numbers marked "proposed" are Claude's; Hans may change them.

## Job 18 [x] brief: finish the first spring

**Why:** job 14 (docs/playtests/first_spring.md) stopped on day 10. Five tasks were never seen finished
in a real game: Paloma's field guide, Quiet as a rabbit, A friend at dusk, Soup for Marguerite and the
Spring Supper. Hans can't tell yet if a player can reach the end of the first story.

**What to do**
- Same rules as job 14: testing off in your own copy only, scripted buttons, real walking.
- One careful player who follows the journal's hints. Play until the Spring Supper is done or day 20,
  whichever is first. Write down the day each of the five tasks finishes.
- Where a task gets stuck, say what the player saw and which hint would have helped. Look hardest at two
  spots from job 14: three different catches for the field guide, and selling every carrot before the soup.
- What happens when spring ends before the supper does? The task must still be possible.
- Check that the invitation to the Fivesday market can be reached.
- Fix only clear bugs and unclear hints, each with a test. **Don't change prices, growth, energy or
  counts.** Hans took two of the first report's numbers: the raccoon now
  eats for 8 seconds and the stand task asks for 5 vegetables. Hens stay at $30. Play with those.

**Hand in:** a second part in docs/playtests/first_spring.md, half a page.

## Job 19 [x] brief: a cold cellar

**What's there now:** each crop has a keeping time for cold storage (data/crops.lua `keeps`). In the bag it
lasts half as long (`freshness.keepsOut` in src/freshness.lua). There is no cold place to put it.
It's phase 2 of the market in docs/design.md 5a.

**What to build (smallest version)**
- One small cellar, crafted from wood and stone (proposed: 8 wood, 6 stone; check the item IDs) and
  set down outdoors like the coop. It can be moved when empty.
- A opens a short list: put in or take out, one kind at a time. It holds 40 (proposed).
- What's inside keeps its full `keeps` time. Cured crops (onions, squash) keep the same as today.
- **Moving food in and out never makes it fresher.** Each batch remembers its picking day and how much of
  its life is used up. Find the simplest rule that can't be cheated, explain it in the pull request
  and test it. A spoiled batch becomes scraps, as in the bag.
- Oldest comes out first. The list shows the usual words (just picked, fresh, tired).
- Selling, cooking and tasks still count only what's in the bag. Say so in the hint.
- A simple stand-in in palette colours. List the pictures needed.

**Tests:** in and out many times, a full cellar, half a batch, cured crops, spoiling inside, moving it empty
and full, save and load, and an older save without one.

**Not in this job:** upgrades, ice, preserves and jars, several cellars, or a room to walk into.

## Job 20 [x] brief: people bring back what they grew

**What's there now:** villagers who buy a seedling remember it, and Thea can ask after 2, 5 and 9 days
(src/seedlings.lua, data/seedlings.lua). Hans sells seedlings at a real market, and people do tell him
how they turned out. After the last question nothing more happens.

**What to build (smallest version)**
- When a named villager's plant did well and Thea has asked at the last stage, they bring her
  something from it within two days (proposed): a letter in the mailbox with one or two of that crop.
- The letter is in that person's own voice, short, and different for each villager. No real brand or
  place names. Put the words in data/seedlings.lua.
- One gift for each seedling remembered. Never for plants lost to frost.
- The gift counts as picked the day it arrives, so freshness works.
- Thea gets one short answer when she next talks to them ("I made soup with it"), using the player's
  own name where a name is needed.
- Money, friendship and prices stay as they are.

**Tests:** a plant that did well, one lost to frost, a second seedling, two people at once, mail together
with seed packets, save and load between asking and the gift, and older saves.

**Not in this job:** flower seedlings, new crops, or villagers with gardens you can see.

## Job 21 brief: a little more speed

**Why:** the target is 60 frames a second. tools/r36/estimate.sh guesses in the mid 50s for the farm and
the house; every other place reaches 60. New things are added to the farm every week.

**What to do**
- Read docs/current_state.md on still things (src/stills.lua) and painted sheets first.
- Measure `main` and your branch by turns, at least three times each: single runs differ by about 10%.
- Find the three biggest costs on a full farm and in the house, and fix those that are simple.
- Nothing may look different. Compare 720x720 screenshots with the same seed, pixel by pixel.
- Don't lower picture sizes, add shaders or go over the 64 MB art limit.
- Stop when both reach 60 in the guess, or when what's left would make the code harder to read. Say which.

**Hand in:** the times before and after in the pull request. It's still a guess until Hans plays on the R36.

## Jobs 22 to 24: from your own list, made smaller

Your list numbered these 18, 19 + 20 and 24. Those numbers were taken, so they are 22, 23 and 24 here.
Finish 18 to 21 first. Start from the newest `main`. If the cold cellar (#199) isn't merged yet, start 22
from `codex/cold-cellar`, because both change the save version, and say so. Start 23 from 22.
Numbers marked "proposed" are Claude's; Hans may change them.

**The calendar is changing (Hans, 2026-12-22).** Another thread is building five-day weeks (Onesday to
Fivesday, market on Fivesday) and eight months, two to a season, so a season grows from 10 days to about 30.
Never type 7, 10 or 40 days into new code: ask data/calendar.lua. Findings from the first two playtests are
for the old 10-day season. That change also needs a save version, so whoever merges second takes the next one.

## Job 22 brief: soil that remembers

**What's there now:** compost, mulch, weeds, good neighbours and soil steps. A bed forgets what grew in it.

**What to build (smallest version)**
- Each crop gets a plant family in data/crops.lua (table below). A tile remembers the family of its last
  crop, and whether it's tired.
- Planting the same family again right after makes the tile **tired**: that crop grows 15% slower
  (proposed). It never yields less and never dies.
- A different family, or finished compost, clears it. So does a winter's rest.
- A crop picked many times counts once. Flowers have a family too. Clearing a sprout doesn't count.
- A tile that had two different families in a row, or compost, is **lively**: now and then a small worm
  shows when Thea loosens or rakes it. Looks only, no bonus, so it doesn't pile onto compost and neighbours.
- Before she plants: "Carrots were just here. Something different would do this bed good." One short line,
  only when the chosen seed is the same family.
- A tired tile looks a little paler. Use the drawing composted ground already uses (src/world_draw.lua).
- The journal gets a short page on families, in the hero's own words.
- The push seeder and seedlings follow the same rule. Weigh compost's 25% with the 15%: say the result.

**Families:** carrot and cilantro = carrot. Tomato and pepper = nightshade. Green beans and snow peas = pea.
Onion and green onion = onion. Cauliflower, bok choy and gai lan = mustard. Squash = gourd. Corn = grass.
The three flowers = daisy.

**Real facts:** plants in one family share pests and diseases, and take similar things from the soil. Growers
try to wait three or four years; in a small garden, changing family each year still helps.
Source: https://hort.extension.wisc.edu/articles/using-crop-rotation-home-vegetable-garden-0/
That page doesn't list cilantro, bok choy, gai lan or the flowers, so find a source for those. Put it in research/crops.lua.
The game counts crops, not years, because a game year is short. Say that in a comment.

**Tests:** same family twice, a change, compost, winter, many picks, frost, a raid, seed ribbon, squash vines,
seeder, seedlings, covers, save and load, and an older save (no tile starts tired).

**Not in this job:** nutrients as numbers, pH, soil tests, cover crops, or a smaller harvest.

## Job 23 brief: two garden pests and their helpers

**What's there now:** weeds arrive in the morning and A clears them. Ladybugs mark a crop with a good
neighbour (src/garden_marks.lua). The three cut flowers bloom.

**What to build (smallest version)**
- Two pests, as data in a new data/pests.lua: **cabbage caterpillars** on cauliflower, bok choy and gai
  lan, and **aphids** on tomatoes, peppers and green beans.
- They turn up in the morning, spring to autumn, like weeds: at most two tiles a night, never on sprouts
  or in the first five days of a new game (all proposed).
- A crop with a pest grows a quarter slower (proposed). It never dies and never yields less.
- A picks caterpillars off. Watering washes aphids off. The note says which.
- **Helpers:** within three tiles of a cut flower in bloom, ladybugs clear aphids the next morning
  (proposed). The hero notices the first time.
- **Insect netting:** Hans has a painted insect netting that another thread is adding as a cover. If it's on
  `main`, no caterpillars reach a crop under it. If not, leave a clear place for it. Don't build your own.
- One crop never has both weeds and a pest. Shooing animals still comes first on A.
- Two simple marks on the marks sheet if there's room (ask before growing it). List the pictures needed.
- The field guide gets both pests, with what helps.

**Real facts:** cabbage caterpillars chew leaves and hide on the undersides; pick them off by hand, or
cover the plants so the butterflies can't lay eggs. A strong spray of water knocks aphids off, and lady
beetles eat them. Flowers bring helpers in.
Sources: https://www.udel.edu/udel/en/academics/colleges/canr/cooperative-extension/fact-sheets/non-chemical-pest-control-brassicas/
and https://extension.oregonstate.edu/news/dont-panic-manage-garden-pests-smart-safe-strategies
Those pages name other flowers, not our three. Check ours, and say so if you can't find a source.

**Tests:** each pest and its cure, rain (does it wash aphids off? choose and say), a flower near and far, a
cover, winter, first days, the push tools, save and load, an older save, and the speed guess with a full garden.

**Not in this job:** slugs, frogs, sprays, diseases, buying ladybugs, or pests spreading from plant to plant.

## Job 24 brief: play a whole year and report

**Wait for:** the new calendar (above), and jobs 18 to 23
on `main`. It changes how often she sells and how long each season lasts, so earlier numbers would be wrong.

**What to do**
- Same rules as jobs 14 and 18: testing off in your own copy only, scripted buttons, real walking, New Game.
- One sensible player, spring to the end of winter, however long the new calendar makes it. A second, careless one if usage allows.
- At the end of every week: money, what earned it, energy at bedtime, crops lost, tasks done, skill points, idle hours.
- When could she first afford a hen, a hive, a poly tunnel and the hardware store's tools?
- Is there something to do in winter? Which days feel empty or too busy?
- Do tired beds and pests feel like a nuisance?
- Fix only clear bugs, each with a test. **Don't change prices, growth, energy or counts.**

**Hand in:** docs/playtests/first_year.md, one page: the table, the five things that felt worst, and one
number to change for each, with its file. Hans decides.

## Jobs 25 to 27: do them in order, one pull request each

Start from the newest `main`. These don't need each other, so branch each from `main`.
**Other threads are working on these, so leave them alone:** the farm's layout and map (farm.tmx,
data/terrain.lua, data/farmhouse.lua; pull request 213 makes the farm four times bigger), data/painted.lua and
the hero sheets, and the overworld places. Use simple stand-ins drawn from palette shapes, baked once.
Save version 21 is taken by 213, so take 22 and up. Check again before you open the pull request.
Use src/day.lua for every date. Numbers marked "proposed" are Claude's; Hans may change them.

## Job 25 brief: the village notice board

**Why:** your year of play showed long empty hours, little money, and no winter income at all.

**What's there now:** the board stands in Bramblewick and says one line (data/village.lua `notice`, "N" on the
map). Tasks are in src/quests.lua, prices in data/market.lua.

**What to build (smallest version)**
- Each Onesday one named villager pins up a request: 3 to 6 of one thing (proposed). It stays up until the end of the
  following week. A new one waits until the old one is done or gone, so there's never more than one.
- Reading the board shows it: who, what, how many, until when, and what they'll give. A takes it on.
  The journal's To do page lists it. No markers or arrows.
- Hand it over by talking to that person with everything in the bag. All of it at once, never on its own:
  she's asked first, so saved seed or soup carrots don't vanish.
- They pay the stand price and half as much again (proposed), plus one friendship point.
- **Letting one lapse costs nothing.** The note is taken down with a kind line.
- Only ask for what she could really have: crops that can ripen in time this season, using data/calendar.lua and
  each crop's growing time, and what she has unlocked (eggs only with hens, honey only with a hive).
- **Winter has requests too:** stored onions and squash, wood, fibre, stone, eggs, syrup in tapping time.
- Eight to twelve requests as data in a new data/requests.lua, in each person's own voice, with no real
  places or brands. The first weeks of a new game ask for easy things.

**Tests:** every request can be filled in every season it appears, too few items, seeds and tasks that want the
same item, the last day, lapsing, two villagers, both heroes' names, testing mode, save and load, older saves,
and that the first spring's tasks still come first.

**Hand in:** also say what a player who fills every request earns in a year, next to the $811 in your report.

**Not in this job:** daily requests, reputation, penalties, delivery timers, or the townsfolk without names.

## Job 26 brief: fallen leaves and puddles

**What to build (smallest version)**
- **Leaves:** in autumn, up to three small piles a morning turn up under leafy trees on the farm (proposed; never
  under pines and cedars). A gathers one for 1 fibre, which the compost bin uses. They're gone when winter comes.
- **Puddles:** after a rainy day a few shallow puddles lie on paths and packed soil. They shrink through the
  next dry day. Thea walks through them with a small splash. Never on beds, and she can't fill the can from them.
- Both are data, picked by day number so a saved game looks the same when it's loaded.
- Draw them with the still things (src/stills.lua). Measure the speed guess before and after with a full screen.

**Real facts:** leaves are good compost. Find an extension page that says so and put it in research/crops.lua.

**Tests:** each season, no leaves under evergreens, a full day of rain, frost, tiles with crops, covers or built
things, gathering, save and load, and older saves.

**Not in this job:** slipping, ice, floods, snow shovelling, leaf mould, or raking the whole yard.

## Job 27 brief: stepping stones, garden edging and a birdhouse

**What to build (smallest version)**
- Three things to craft and set down outdoors, like the compost bin (proposed): a **stepping stone** (1 stone, makes 2),
  a length of low **garden edging** (1 wood, makes 2) and a **birdhouse** (3 wood).
- Stones lie flat and she walks over them. Edging runs along a row or a column and turns to match its
  neighbour. She can step over it. The birdhouse stands on a post and blocks its tile.
- The birdhouse can be painted with the tins she already has (data/paints.lua).
- B lifts any of them back into the bag. Nothing is ever lost.
- **Only for looks**, and the item text says so. No bonus, and no birds yet: birds are their own job.
- Up to 60 pieces on the farm (proposed). Check the speed guess with all 60 on screen.

**Tests:** setting each on every kind of ground, on a bed, by water, on a plot with a cover or trellis, lifting,
the limit, painting, walking over, animals and companions finding their way round, save and load, older saves.

**Not in this job:** fences, gates, statues, benches, flower beds, or decorating the village.

## Jobs 28 to 31: keep off these

Other threads are changing the town and its stalls, the wild places and battle tools, and the clothes. Don't edit
data/village.lua, data/town_things.lua, the wild places' maps, src/encounter.lua, or the hero and outfit files.

## Job 28 brief: old farms still open

**Why:** saves went from version 1 to 25 in under three weeks. A broken save would lose a kid's farm.

**What to do**
- Make one small saved farm for each version whose shape changed (git history shows what each wrote), and a test
  that loads each, saves it, and loads it again. Money, crops, animals, tools and built things must all be there.
- Also try: a file cut off half way, an empty file, a missing backup, and a save from a newer version than the game.
- Fix clear bugs, each with a test. Don't change what a save holds unless a bug needs it.
- **One tidy-up:** painting a birdhouse passes the plot itself in the farm action (src/farm.lua `paintTarget`).
  Send its plot number instead. Check the other farm actions for the same thing: an action must be small and
  plain, so a second player's handheld can receive it one day.

**Not in this job:** building two-player, more save slots, or online saves.

## Job 29 brief: insect netting

**What's there now:** covers are data in data/covers.lua, and src/pests.lua already looks for `blocksCaterpillars`.

**What to build (smallest version)**
- A one-tile cover like the low tunnel, set end to end over a bed and moved with the shovel.
- It keeps cabbage caterpillars off. Rain gets in, and it gives no frost protection.
- It doesn't trap: a caterpillar already there stays until A picks it off.
- It costs less than a low tunnel. Propose the price and say why.
- Aphids, weeds, raccoons and rabbits still get in (proposed). The item text says what it does and doesn't do.
- Hans has a painted netting that Claude will cut out and add, so use a stand-in shape.

**Real facts:** netting only helps if it goes on before the butterflies lay. Find an extension page and put it in
research/. Our cabbage family crops don't need bees to give a harvest, but squash does: find out whether
netting should stop squash being pollinated, and propose an answer without building it.

**Tests:** each cabbage crop, rain, frost, a caterpillar already there, beside a low tunnel, a trellis, moving it,
save and load, older saves, and the speed guess with a full bed covered.

## Job 30 brief: winter chores

**Why:** your year of play found 18 winter days with at least 15 idle hours each.

**What to build (smallest version)**
- Up to two small chores a morning in winter, on the farm only, picked by day number (proposed): **brush snow off** a
  low tunnel or cold frame, **knock ice out** of the hens' water, and **stack fallen branches** after wind or snow.
- Each is one press of A by the thing itself, and only turns up if she owns that thing.
- Branches give 1 or 2 wood. The other two give a kind line and a little of the matching skill (proposed).
- **Skipping one costs nothing.** Nothing breaks, no hen gets sick, and the chore is gone the next morning.
- Lines are the hero talking to themselves, with a memory of Mum or Dad now and then.

**Tests:** a farm with none of those things, one with all of them, the first and last winter day, a mild day, both
heroes, chores left undone, save and load, older saves, and that wood from chores stays a small part of winter income.

**Not in this job:** shovelling paths, heating, cold damage, or new tools.

## Job 31 brief: slugs and a toad

**What to build (smallest version)**
- **Slugs** on bok choy, gai lan and young seedlings, the morning after rain, spring to autumn. Use data/pests.lua
  and the same rules as caterpillars: slower growth only, never dying, never less at picking. A picks them off.
- They count towards the pest limit that's already there, so there are never more pests in one night than now.
- Straw mulch keeps the ground damp, which slugs like. Say what you find, and don't punish mulch in the game.
- **A toad house** to craft from stone: a cool, shady shelter. A toad may move in by day number, spring to autumn.
  Slugs within three tiles are gone the next morning (proposed), like ladybugs and aphids. One toad house for now.
- The toad sits by its house in the evening. No catching, taming or fighting it.
- The field guide gets both. The American toad is already in research/wildlife.lua.

**Real facts:** toads eat slugs and shelter in cool, damp, shady places. Find an extension source for both.

**Tests:** dry and rainy days, near and far from the toad house, with and without a toad, winter, other pests on the
same night, moving the house, save and load, older saves, and the speed guess with a full garden.

**Not in this job:** frogs, ponds, bait, salt, or slugs in the greenhouse.

## Jobs 32 to 35: keep off these

Hans is deciding how paths, ground and water's edges should look, and other threads are in the town's stalls, the wild
places and the clothes. Don't change how ground, paths or shores are drawn, data/village.lua, data/town_things.lua,
the wild places, src/encounter.lua, or the hero and outfit files.

## Job 32 brief: play the first spring and a winter again

**Why:** since your year of play the farm is four times bigger, and it gained requests, leaves, netting, chores,
slugs and a toad. Nobody has played them together with testing mode off.

**What to do**
- Two New Games with testing off in a separate copy, as before: one careful, one casual. Play all of spring to the
  Supper, then two weeks of winter. You may skip quickly through summer and autumn, but say how.
- For each week: cash, energy, tasks done, plants lost, requests filled, chores done, idle hours.
- Say where a new player would be lost, bored or annoyed, in plain words, with the day and place.
- **One thing to check first:** on day 1 a branch is left at column 3, row 8 "so it's easy to find" (src/pickups.lua).
  The farm has been laid out again since, and junk now lies on that tile. Move it to open ground near where she starts.
- Do the 12 spring tasks still make sense on the bigger farm? Check that every walk is reasonable.
- Report in docs/playtests/second_play.md, one page. Suggest at most five numbers, and don't change any of them.
  Fix clear bugs only, each with a test.

## Job 33 brief: what can I still plant?

**Why:** seasons are 30 days now, and a kid can't work out whether a crop will ripen in time.

**What to build (smallest version)**
- A "Planting now" part at the top of the journal's Farm page: each crop whose seeds she has, or that the store sells
  this season, with one of three plain answers: plenty of time, plant it soon, or too late this season.
- Work it out from each crop's growing time, the season's speed and src/day.lua. Never type day counts. Skills, tired
  soil and covers change the time, so keep it a rough guide and say so.
- The same few words beside the seeds in the general store, if they fit at the normal text size.
- It's the hero's own notes ("I've still got time for..."), not a table of numbers.

**Tests:** the first, middle and last day of each season, warm and cool crops, a crop under a cover, no seeds at all,
both heroes, long names on the 720 screen, and that a crop marked "plenty of time" really does ripen.

**Not in this job:** a planner, reminders, or new crops.

## Job 34 brief: a farm job for the barn cat and the raccoon

**What's there now:** the rabbit grazes tall grass and the fox guards (data/animals.lua `job`). The barn cat and the
rescued raccoon do nothing on the farm.

**What to build (smallest version)**
- **Barn cat, mouser:** sometimes leaves a kind note that no mice got at the stored seeds, and gives one seed she
  already grows (proposed). Nothing is lost without a cat: don't add mice as a problem.
- **Raccoon, forager:** some mornings turns up one stone, wood or fibre from the farm (proposed).
- Both use the same data shape, skill levels and lazy days as the rabbit and fox, and at most one find a morning each.
- Say how much it adds in a season next to a week of ordinary gathering. It should be a pleasure, not an income.

**Tests:** wild and tame, each level, a lazy day, winter, both animals together, a full bag if there is a limit,
the same day loaded twice gives the same find, save and load, older saves.

**Not in this job:** animals watering or harvesting, orders to give them, or new animations.

## Job 35 brief: draw a covered garden faster

**Why:** you measured 94 beds under netting at about 105 more drawing calls than bare beds. The farm is already
the slowest place on the R36.

**What to do**
- The netting is Hans's painting now, in assets/sprites/painted/covers.png with the cold frame and low tunnel. They're
  drawn one at a time, mixed in with the crops, from a picture of their own, so every one breaks the group.
- Find the cheapest way to keep them in the group (src/stills.lua, and the shared picture in data/painted.lua). The
  sheet is 460 x 432. There may be room if it's cut into pieces.
- They must look exactly the same, in front of and behind crops and Thea, in summer and winter.
- Numbers before and after: bare beds, 94 beds under netting, 94 under low tunnels, and the ordinary farm. Three runs each.
- If it isn't worth it, say so and change nothing.
