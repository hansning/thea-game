# Big jobs for ChatGPT (Codex)

Hans wants the usage-heavy work done by ChatGPT, so Claude can stay light (2026-12-21).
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
10. [ ] **Companion planting**, a few real pairings (Hans, 2026-12-22). Brief below.

New game features only go on this list when Hans picks them (jobs 6 to 10 were his).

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
