# First 30 minutes — a guided homecoming (2026-12-24)

Claude implementation brief. Read [opening_cinematic.md](opening_cinematic.md) and [character_progression.md](character_progression.md) with this. Keep changes small; no new parallel quest engine, maps, combat, art generation or UI framework. The player should feel at home before feeling taught. Canadian spelling; first-person thoughts, no grisly details or explanation of how parents died.

## What is already there (verified main, 2026-12-24)

- src/title.lua / hero_page.lua / job_page.lua: Thea or Leo, appearance, custom name, seven jobs. Add choice of starter pet before final confirmation.
- data/cutscenes.lua / src/cutscene.lua: five pictures followed by walk, fox and raccoon; use updated cinematic brief to shorten arrival and remove those animal cameos.
- data/quests.lua / src/quests.lua / src/quest_hooks.lua: existing first-spring chain. q_home = sort 3 boxes; q_shed = clear shed; q_bed = mow, dig, rake, plant, water 4 each; q_wick opens after q_home + q_bed and visits three named villagers. q_cat starts day 2 after q_bed, pet cat on 3 different days. q_raccoon follows q_wick. Preserve all stable IDs and downstream dependencies; don't create a competing tutorial.
- data/opening.lua / src/opening.lua already implement soft rails, 0.5 clock while held, thoughts every 2/35/60/90s without progress, seed rescue, fatigue/water/tool hints, day 4 escape hatch and late town scene. main.lua checks top gate and calls opening.scene for quest scenes; game_save persists opening flag. Improve this as below; don't add another gate/controller.
- main.lua resetFarm gives shovel and can, seed selection carrot, remaining tools in garden shed; data/house.lua sorted boxes yield seeds and items, first sorted box unlocks Dad's fix-it list (journal). Existing tool auto-selection and A interactions work. Preserve existing carrot starter seed flow (earlier bok choy proposal would require more changes; use bok choy later).
- src/critters.lua / data/animals.lua: currently always creates tame barn cat plus other animals; cat starts tame, quest hook keeps near porch, pet naming via src/companion_names.lua, follow via bell, saved by stable animal IDs. No dog defined in this farm animal list. New dog requires species definition and integration, not a second pet engine. src/raccoon.lua currently can raid first night; must delay for new tutorial farms only.
- Existing save system resumes at bedside in morning; opening state is saved. Tests: tests/opening.lua, tests/stats.lua, tests/hero.lua, tests/companions.lua, tests/old_farms.lua, tests/sim.lua. Calendar day 1 is Mudpril 1. Testing mode skips story and has separate slot, free tools/energy and boosted progression.

## Confirmed vs proposed

Confirmed: choose hero/name, dog or cat, job before intro; six named stats; first animal encounter is selected stray dog or barn cat; raccoon later; soft rails prevent wandering out prematurely with first-person reminder. Farm decline reflects power-dependent ecological farming; no EDEN cutscene.
Proposed implementation details: preserve current 4-plot/3-box counts, 0.5 clock, day-4 safety release, optional pet acceptance and free-point allocation, named pet and repeatable approach, raccoon delayed until day 2 or later; approximate timing below. Don't force player to spend points, adopt pet, fight, repair anything skill-gated or meet everyone to regain freedom. Confirm numerical balancing separately; these are defaults for the first pass, not new long-term requirements.

## First-session beats (real minutes, not hard timers)

| Time | What player does | Success |
|---|---|---|
| 0–2 | Existing hero customization, name, new pet preference, existing job | New-game options confirmed |
| 2–3:15 | Five cinematic paintings | Arrival or skip |
| 3:15–6 | Walk on farm, discover porch/house; first pet appears | See selected animal / choose approach |
| 6–9 | Greet, offer care, optionally name starter | Companion adopted or deferred |
| 9–12 | Enter house, read note, sort three boxes | q_home done |
| 12–14 | Dad's fix-it list, Skills page | Notice points; optional spend |
| 14–16 | Recover old tools in shed | q_shed done |
| 16–21 | Mow, dig, rake, sow, water four patches | q_bed done; exit released |
| 21–27 | Visit Bramblewick, greet Marguerite/Owen/Paloma as time permits | q_wick existing steps progress |
| 27–30 | Return and rest; new day | Existing sleep/save routine |

A fast player may finish earlier; slower players may take multiple days. Keep 0.5 opening clock if useful, but no timed completion or forced bedtime. If late, defer Wick visit until morning. First 30 minutes are about satisfying initial loop, not finishing every system.

## Exact player-facing text and triggers

Use existing thoughts/sayNext, short in-world scenes/quest notes and actual mapped input jobs; controller labels shown below assume existing default mappings. Avoid stacking modal hints. Give first-time thoughts once when condition met, then only contextual reminders after idle or boundary bump. Don't interrupt naming, a tool animation, sleep or other modal page. No quest arrows, markers or invisible teleport.

### 1. Arrival, first contact

After cinematic control: "Well... here I am. It's a little more overgrown than I remember."
After walking a short distance or approaching porch: "I should see if the house is still all right."
Optional interact ruined foundation: "The barn can wait. I'm not ready to look at it."
Don't require inspection or scripted walk; house and pet are reachable from gate by current geometry.

When approaching designated safe porch spot (not random far-off spawn), selected companion appears and holds near porch:
- Dog: "Oh! Hello there. Where did you come from?" / "Are you hungry too?"
- Cat: "Well, hello." / "Have you been looking after the place while I was gone?"
- Shared: "I suppose we could both use a friend." 
- Interaction labels: "Say hello", then "Welcome home" / "Maybe later"; after accepting: "What should I call you?" Use existing companion naming keyboard; allow default/skip and later rename.
- If returning after deferral: "Still here? I think we could keep each other company."
- After adoption: "All right, then. Let's see what needs doing."

Implement dog/cat discovery as a tiny state within the existing opening/critters pipeline: notSeen -> offered -> adopted or deferred (deferred can return to offered). Before house/other tutorial animal dialogue, direct player to selected animal near door; optional interaction cannot block entering house or gate forever. An initial safe care/gentle greeting is enough to earn trust; food is optional, not required (no carrot-only requirement or Gentle Hands). If using an offer-food beat, provide species-appropriate treat through a guaranteed starter interaction and never make the player buy or harvest it; if existing generic carrot treatment does not fit, implement greeting/petting as minimum instead. Do not feed either bread from the house. No hunger timer, combat, crate, XP grind, or new pet stats requirement. On acceptance use existing tame/bond/follower/companion bell code; emit successful tame once if applicable, do not repeat reward/XP on petting or load. If cat startsTame, treat introductory greeting as adoption confirmation, not a change to all existing cats. Validate no non-selected free starter; other wildlife can resume ordinary spawn once discovery offered (never hide indefinitely if deferred). Starter must be approachable regardless of job/Empathy, no sharp distress or injury.

### 2. Home and belongings

At front door: "It still feels like home."
Reuse q_home indoors note, removing first-day raccoon spoiler:
"Dear {name},

I've aired the house out and left bread in the box.

Your folks' things are still packed up inside. Take your time with them.

When you're settled, come and see us in town. We're all so glad you're home.

Love, Marguerite (at the general store)"
 
First room: "I should put my things away. (Face a box, A)"
After first box reveals fix-it: "Dad left a list of repairs. Some of them will take skills I haven't learned yet."
Then: "I've got three points to put towards something. I'll decide what matters most. (Start, Skills)" Use actual available points if different; if none, omit prompt. Existing Fix-it page + Skills page suffice; no forced allocation. Optional skills tutorial line upon opening page: "My old job taught me a few things. I can build on those, or learn something different."
After two boxes: "One more box. Maybe upstairs? (Walk up the stairs.)"
After third: "Mum's diary... I'll keep that somewhere safe."
Retain existing diary/rewards, but correct gendered hero pronouns (q_home's "Told her" -> "Told {them}" or neutral "{name} asked about the dandelions. The bees wake up hungry, and dandelions are breakfast."). Existing heroText handles {name}/{they}/{them}/{their}; audit hero-directed she/her, not NPC pronouns.

### 3. Garden shed and first bed

Reuse q_shed, q_bed, existing scenes shed/bed and opening thoughts. Shorten each camera scene to one location reveal plus one useful line; avoid duplicate scene, letter and thought. Actual tool chain is shovel/rake/scythe, not hoe.

| Trigger | First thought |
|---|---|
| q_shed unlocked | "Dad kept his good tools in the shed below the porch. I could shift those boards. (Face the shed, A)" |
| Shed cleared | "He even left them sharp. Thanks, Dad." |
| q_bed unlocked | "Dad circled the old field on his map: good soil. Four little patches to start." |
| Mow | "The tall grass first. (Face tall grass, A)" |
| Dig | "Now the old field. The soil needs a little air. (Face bare soil, A)" |
| Rake | "Mum always raked the beds smooth. (Face the soil I dug, A)" |
| Plant | "A few carrot seeds. Mum saved these for a good year. (Face a raked bed, A)" |
| Water | "And a good drink of water, or they won't grow. (Face a planted bed, A)" |
| Bed done | "Four little rows of seeds. It's a start." |

Keep four counts for existing quest; verify actual planted tiles and watered plots, not mindlessly pressing A on same tile. q_bed already uses event counts/catch-up; reuse and guard repeat actions only where the existing rules allow fabricated progress. Allow legitimate out-of-order work/catch-up and any valid seed, not a deadlock because player planted before note. If no seeds: existing spare packet of six carrot seeds, once per stockout while tutorial held, avoid free infinite farm economy or spam, use existing recovery logic with safe exit if cannot plant. If empty can: "The can's empty. The old well is just below the field. (Face it, A)" Do not require Tinkerer repair; existing well functions. If lacking tool: use current needs/fetch messages and existing automatic tool selection. If exhausted: "I'm worn right out. Mum always said the work will still be there in the morning. (My bed is upstairs, A)" Sleep is allowed even before tutorial completion. No instant growth.

### 4. Soft rails

Keep existing opening flag only for new real games. Gate lasts until q_home + q_shed (through q_bed) + q_bed complete, or existing fail-safe day 4; release must be permanent on success even if scene skipped, inbox unacknowledged or it is late. Current opening.scene clears flag when q_wick scene plays; ensure actual completion/unlock and save/load agree independently of cinematics. Pre-existing saves without flag never get trapped; in-progress legacy tutorial with flag continues without resetting progress. Use existing main.lua gate guard and apply it to all farm-to-overworld transitions (check exits through fence gaps or alternate routes); do not block entry, indoor doors or ordinary farm movement. Bump returns a single thought on existing cooldown; no teleport and no repeat each frame. If no valid step or already complete, do not strand player. 

| First unmet stage | Gate dialogue |
|---|---|
| House not entered / no boxes | "I should have a look around the farm first. The house can tell me a lot." |
| Boxes incomplete | "I'd like to unpack before I wander. There are still boxes in the house." |
| Shed incomplete | "I wonder where Dad kept his tools. I'd better check the shed first." |
| Mow | "I should clear a little space for the garden before I head out." |
| Dig | "I'd like to finish digging that bed first." |
| Rake | "Those beds are still all lumps. I'll smooth them out first." |
| Plant | "I'd like to get something growing before I head into town." |
| Water | "Better water those seeds before I go anywhere." |
| Exit unlocked | No restriction, no wall dialogue. |

Never add pet adoption, point spending or a skill-gated repair as a gate condition. Day 4 fallback remains even if some tasks impossible or skipped (mark opening no longer holding persistently, while incomplete quests remain available). Keep rate-limited 0.5 clock while held, normal clock after release. Test partial progress boundary hints (opening.wall currently uses wallAfter for n>0; ensure fallback to wall if no wallAfter).

### 5. Bramblewick

On exit release: "That should be enough for now. I wonder who's still around in the Wick. (Out the gap in the top fence, then follow the road east.)"
Late: "They'll be closing up by now. I'll go in the morning. (My bed is upstairs, A)" No gate re-lock.
First meeting with Marguerite, via existing q_wick/villager interaction:
"{name}? Is that really you? We heard you were coming home."
"Your mum and dad would have been so happy to see you here. Come by whenever you need anything, all right?"
Keep existing q_wick objectives/reward ($10 after three distinct greetings) and quiet reminders for Owen and Paloma. Don't require meeting all three immediately, buying anything, selling before harvest or visiting a shop at an impossible hour. Shops/social tutorial through ordinary existing interactions. Later q_stand, market, field guide, etc. remain unchanged.

### 6. First night and later wildlife

On first voluntary bedtime after basic garden: "First day home. The farm needs more work than I imagined. But I've got seeds in the ground and a roof over my head. I think I can make this work." Use only if first day and bed planted; fallback for day-one early sleep: "It's been a long day. I'll take it one step at a time." If completion occurs later, don't falsely call it first day. One short journal note before normal sleep/save; no forced time skip, no blocking modal on every night. Day two: natural daily routine; no new all-systems tutorial.
Raccoon: push actual first possible crop-raider visit to day 2 or later for newly created tutorial farms, ideally once green crops exist and starter encounter has been offered; no raid on first night even if sleeping early (guard both live update and raidWhileAsleep, not just cutscene). Respect weather/fences/ordinary visitation rules; never spawn a scripted raccoon before starter; existing q_raccoon after Wick can remain but adjust text/availability if it would spoil first encounter ("Something's been nibbling the gardens. There are ways to keep wildlife away without hurting it."). After seeing evidence/actual raccoon: "Looks like I'm not the only one who's made a home here." Teach existing deterrents; combat/taming later and optional. Do not reset behaviour for existing saves.

## Integrating selected pet and existing q_cat without duplicate progress

- Persist preference and starter encounter state at farm level before reset/critters placement; reuse saved animal by ID, bond/name/trust/companion bell. Existing resetFarm runs critters.reset then quests.reset then critters.newDay; game_save loads animals before quests. Ensure preference is available both paths; avoid default startsTame resurrecting an unwanted cat on dog farms. Never re-roll or generate selected starter from replay/Continue. Stable species ID suggested base.stray_dog, alongside existing base.barn_cat. Confirm naming with Claude and inspect all data/sprites/companion/field-guide lookups to avoid missing ID crash; no new combat abilities in this brief.
- q_cat is currently optional post-bed day-2 three-day petting objective; retain legacy ID and completion/reward semantics for existing cat saves. For new farms, adapt that existing quest/hook to selected animal (title, what/needs filters, text and porch location) or use a new companion-care quest for dog with explicit equivalent migration; do not run both. A simple immediate welcome is not three days of training. Keep later daily pet-care optional: "A little attention each day goes a long way." Never gate Wick on it. Quest skip logic for missing species currently quietly completes steps; ensure dog preference doesn't skip real dog care or issue wrong cat message, and no stray cat quest references in downstream chain. Avoid granting earlier rewards twice. Confirm old save with partially finished q_cat still completes normally.
- Reuse existing naming keyboard, critters.petMode/bell, saves, journal/field guide. For dog archetype minimal idle/walk/follow/pet and proper species-specific placeholder if art unavailable; ask local artist pipeline for approved dog art later, do not recolour a cat/fox as a dog. Do not claim visual polish until correct sprite is available. Companion skills/jobs remain unchanged for cat; new dog-specific perks/combat/moves are later work. Dog without optional combat profile must safely opt out of combat UI rather than crash. No two starters, no NPC-like simulated dog system.
- Make starter visible/reachable in first approach; if player goes directly indoors, offer encounter on porch when leaving instead, or a prompt before entering without blocking forever. Wild fox/cottontail cannot pre-empt first authored animal encounter; retain already-existing normal wildlife later.

## Implementation order and acceptance tests

1. Character choice + save/migration (see progression); no new game starts before all options confirmed.
2. Cinematic text and shorter playable handoff (no new paintings); check replay and skip.
3. Starter species and encounter; re-use quest/critters; verify dog data completeness, proper visuals later.
4. Adjust existing opening thoughts, quest text, progression gating and first-night raccoon suppression; no new quest engine.
5. Play through real game first, then test mode and old saves. Profile R36 and browser; report actual timings, not guessed commercial readiness.

Run luajit tests/opening.lua, tests/stats.lua, tests/hero.lua, tests/companions.lua, tests/old_farms.lua and tests/sim.lua; extend tests for selected species, lifecycle, no repeat, and gating. Inspect existing tests/quest and cutscene suites and run where present. Required manual scenarios:
- Both heroes × dog/cat, custom/default names, all jobs checked for stat budget. Confirm/back retains choices; no slot destroyed before final confirmation. Name entry and Skip on controller including long/blank names.
- Arrive normally, skip during every shot, replay from home/town: same new-game start, correct restored replay position, no re-adoption/duplicate XP or resources. Hero custom appearance in gameplay.
- First authored animal always chosen starter; both accepting and deferring, naming/skip, call and recall, save/reload (at offered, adopted, deferred after supported sleep/save), no other free starter, no encounter replay on load. Old cat retains its name, bond, care objective and appearance.
- Attempt exit before every phase, through actual alternate transition if present; correct cooldown/line including partial counts; after bed despite skipped scene/letter, instant permanent release. Day 4 no trap; no skill/pet gate. No lost progress on sleep or reload.
- Exhaust seeds, water, energy, leave tool in shed, plant/mow before note, donate/sell starter supplies if possible, repeat A on same patch, arrive late. Confirm recovery, no softlocks or unlimited rewards.
- Day one no raccoon visible or crop loss even if player stays up/sleeps; from day two normal wildlife rules resume when eligible (test weather/fence); q_wick and subsequent chain still operate. Testing skips rails/intro and keeps testing cat/kit; legacy real saves do not get new tutorial or raid-suppression applied.
- Read all new text at 720x720 with actual fonts (26 minimum); handoff under ~75 seconds normal reading, first crop by ~21 minutes and first freedom by ~30 for novice on PC and handheld (not mandatory deadlines). Test gamepad, browser compatibility, no mandatory art/audio dependency. Note any untested device or missing dog art. Do not build later mechanics or publish beyond normal project workflow without Hans's go-ahead.

After code implementation, update docs/design.md, current_state.md and CHANGELOG.md with exact approved decisions, tests and what remains. This PR is documentation only.
