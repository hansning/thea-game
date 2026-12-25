# Character creation and progression — six stats (2026-12-24)

Companion to [first_day_tutorial.md](first_day_tutorial.md). Implementation brief for Claude, not a request to rewrite the game. Read CLAUDE.md and matching current_state sections first. This brief supersedes the older seven-stat naming direction once implemented.

## Confirmed by Hans

- Before cinematic: choose boy or girl, custom name, dog or cat preference, old city profession. Profession gives a head start, not a permanent class. Keep gender/appearance independent of stats and pet.
- Six player stats: **Fitness, Handiness, Smarts, Awareness, Empathy, Charm**. Fitness consolidates Strength and Endurance. Others are display renames. Separate hero and companion progression as before.
- Retain existing seven professions and five starting points + three discretionary points (existing allocation budget); spend points through the Skills journal. Level earns one point; stat cap 10, skills derive from prerequisites. No exclusive classes or forever-inaccessible skills.
- Selected pet is first animal encounter; boy/girl and job do not affect eligibility.

## Reuse current character creation

Verified main: src/title.lua -> src/hero_page.lua -> src/job_page.lua -> main.lua startNewGame(spot, choices). Hero page already supports Thea/Leo, name, skin, hair, cut, shirt and on-screen input; internal hero IDs 'thea'/'theo' (Leo is display name). Preserve stable IDs, optional cosmetics, default name, preview, cleanName, existing controller/text handling, wardrobe, existing save summaries. No new character editor. Add a small pet choice page/row between hero and job, only on New Game; labels "Dog person" / "Cat person"; prompt "I've always been more of a..." (proposed default Cat, matching existing pet). Back returns to previous page with selections intact. Job page currently lists all seven job names and points, data-driven. Keep that list and text; display new stat labels. Confirm only on final page; cancel/back must not wipe slot or create a pet. Testing Change hero remains a cosmetic edit, not a pet/job reroll. Testing quick start remains separate and skips story; keep existing cat and testing benefits, allow dog in a dedicated test fixture if needed. No new art or UI engine.

Exact prompts:
- "Who is coming home?" / "Name" / "Continue".
- "I've always been more of a..." / "Dog person" / "Cat person".
- "Back in the city, I worked as a..." / seven existing jobs, descriptions below.
- Optional confirmation: "Ready to go home?" / "Begin" / "Back". Existing final job confirmation may serve this purpose rather than another page.

## Current source and proposed numerical conversion

data/stats.lua defines the jobs, nine skills and XP. src/stats.lua derives skills from values, exposes energyMax/energyCost/wakeHour/shopPrice, saves xp/today/points/job/values. src/journal.lua Skills/Fix-it read names and prerequisites from data. The title job page draws starting values from the same data. Keep stable job and skill IDs and all existing effects (except explicit approved balance adjustments).

Prefer keeping internal IDs dexterity, intelligence, observation, empathy, charisma for the five display renames; add fitness ID for consolidated stat. No dual independent hidden Strength and Endurance. Audit all direct reads (grep src/, data/, tests/) and update gameplay, tooltips, repair requirements, journal, tests; preserve IDs in existing skill/recipe/quest lookups. Use source-of-truth helpers rather than duplicated arithmetic.

| Display | Internal ID | Description |
|---|---|---|
| Fitness | fitness | Physical work, lifting and stamina |
| Handiness | dexterity | Building and mending |
| Smarts | intelligence | Learning, recipes and how things work |
| Awareness | observation | Plants, tracks and small signs |
| Empathy | empathy | Understanding animals |
| Charm | charisma | Getting on with people |

### Proposed profession values — approve before tuning

Each row sums to 5. No new professions required. Retains all but Cook exactly after collapsing old physical stats; Cook moves one physical point to Handiness (was Strength 1 + Endurance 2, Dexterity 1, Charisma 1), allowing two abilities to be reached with two discretionary points.

| Job (existing base.* ID) | Fitness | Handiness | Smarts | Awareness | Empathy | Charm | Existing description |
|---|---:|---:|---:|---:|---:|---:|---|
| Nurse (nurse) | 2 | 0 | 0 | 1 | 2 | 0 | Long shifts and steady hands. |
| Carpenter (carpenter) | 2 | 2 | 1 | 0 | 0 | 0 | Most things can be fixed with a saw and patience. |
| Teacher (teacher) | 0 | 0 | 2 | 0 | 1 | 2 | Good with people, better with questions. |
| Cook (cook) | 2 | 2 | 0 | 0 | 0 | 1 | A busy kitchen teaches you to think on your feet. |
| Engineer (engineer) | 0 | 2 | 2 | 1 | 0 | 0 | Every broken thing is a puzzle. |
| Vet tech (vet_tech) | 1 | 0 | 0 | 2 | 2 | 0 | Nervous animals were all in a day's work. |
| Artist (artist) | 0 | 2 | 0 | 2 | 0 | 1 | You notice what others walk past. |

### Proposed Fitness balance, not final

Existing Strength saves 4% action energy per point; Endurance adds 5 maximum energy per point. New candidate: Fitness adds 3 energy per point (100–130) and reduces action cost by 2% per point (0–20%). This avoids doubling physical value per point, but reduces the maximum physical work capacity; validate against real first-day energy/play pace and consider adjustment if too restrictive. Use existing energy base and day start constants. No changes to other everyday effects.

| Existing skill (stable ID suffix base.*) | Proposed requirement | Existing benefit |
|---|---|---|
| Clear Rubble (clear_rubble) | Fitness 3 | Move rubble; mend fallen fences |
| Early Riser (early_riser) | Fitness 6 | Wake an hour earlier |
| Tinkerer (tinkerer) | Handiness 3 | Repair pump, dock, cold frames; build frames/tunnels |
| Seed Saver (seed_saver) | Smarts 3 | Save seed via existing crop/recipe rules |
| Keen Eye (keen_eye) | Awareness 3 | Read crop condition |
| Gentle Hands (gentle_hands) | Empathy 3 | Pet somewhat trusting wild animals without carrot |
| Haggler (haggler) | Charm 3 | 10% shop discount |
| Good Neighbours (good_neighbours) | Awareness 2 + Smarts 2 | Companion planting bonus (+1 harvest) |
| Scarecrow Whisperer (scarecrow_whisperer) | Empathy 4 + Awareness 3 | Deterrents remain effective longer |
 
Early Riser at 6 is an intentional proposal to avoid giving two skills at Fitness 3; do not quietly implement it before approval. Other thresholds unchanged. Update skill messages to display names naturally; skills continue to auto-unlock via existing stats.has/announce. No new skill branches in this work. Future Barn Raising concept (Fitness 4 + Handiness 4 + Smarts 3) is not implemented, subject to future design. No mandatory threshold for the first pet or planting/watering.

### XP pacing: outstanding decision

Current 110 + 6*n cost, maxLevel 62, 150 full daily XP then half, tuned for old 40-day year. data/calendar.lua is 8 × 15 = 120 days/year, start spring day 1 of Mudpril, so ~570 playable days to end of calendar year 5. Normal new hero needs 60 - 5 - 3 = 52 earned points. At old curve 52th level cumulative 13,988 XP (about 140 days at 100/day); original pace assumption not current telemetry. Target still max by end of year 5 for average engaged player. Do not rebalance companion XP. Proposed calibration: measure typical XP/day from first-day and spring play; then simulate through current calendar via day helpers. Candidate for 100 XP/day: cost(n)=78+38*n (first 116, total 56,420 for 52 levels); keep first level approachable, but test later gaps. If actual gain differs, tune accordingly. Do not silently set this expensive curve or promise a precise completion year without testing. Normal max 52 earned levels; handle legacy jobless saves (57 available earned points if 3 free and no job), testing and legitimate overflow so no character is barred from max stats. Extra points once all six reach 10 should not create repeated notifications; don't discard legitimate existing unspent points. A cap based on total available attributes or a legacy allowance is preferable to hardcoding one cap for all saves. 

## Save compatibility — proposed migration strategy for approval

Current save.VERSION 30. New data includes selected species/encounter state and Fitness, so bump version per CLAUDE.md and use existing save backup/migration mechanisms (src/save.lua, src/game_save.lua, src/stats.lua, src/critters.lua). Never rename hero/job/skill IDs. Old saves retain their existing cat, nickname, bond, quests and look; no starter respawn, no new exit rail. Save/version migration runs exactly once, not each Continue. Default pet preference cat for pre-choice saves; mark new-pet onboarding not applicable to those saves. Keep testing save isolated.

Suggested loss-minimizing stat conversion: fitness = min(10, old strength + old endurance); refund any sum above 10 into unspent points; other internal values copy 1:1 up to 10; preserve unspent points and job, no recalculation of the existing character from starting career. For old characters who unlocked Early Riser with Endurance >=3 but Fitness <6, preserve the earned perk (one legacy eligibility flag, saved only if needed) if adopting the new threshold; otherwise keep the original effect accessible at 3 pending approval. Do not downgrade already earned repairs or reset repaired objects, recipes or perks. For maxed old saves, all six max, preserve legitimate overflow in points and show no useless level prompts. Validate missing stats (older saves), malformed values, already-converted data; avoid applying twice. If a new XP curve is approved, preserve earned level and fractional progress to next level by mapping old XP using old curve to corresponding new threshold/progress (clamp to new cap, preserve awarded/spent points; no replayed level bonuses); retain a record of legacy earned level/XP if needed for user-facing continuity. If curve unchanged, preserve XP/today exactly. Confirm migration with Hans before choosing grandfather/overflow UX and curve.

## First tutorial exposure

Don't require spending points during character creation. On first sorted box, Dad's fix-it list appears; introduce existing journal Skills and Fix-it pages once, let player choose or defer. "Dad left a list of repairs. Some of them will take skills I haven't learned yet." Then "I've got three points to put towards something. I'll decide what matters most. (Start, Skills)" (use dynamic actual available points if level-up already happened). No stat choice or specific skill is a farm-exit gate. See tutorial for sequence.

## Acceptance checks for Claude

- All seven professions sum to five with three free in real New Game; values only 0–10, no job/hero/pet cross-effects. Back/cancel, custom name and appearance preserved, all slots independent; test both hero IDs and both pet choices across jobs.
- Each of nine existing skills at threshold and one below; dual-stat requirements both needed. All IDs resolve, journal text uses new names; check all old gameplay effect helpers (cost/energy/wake, repairs, seed saver, companion planting, pricing, wild pet, deterrents).
- Run luajit tests/stats.lua, tests/hero.lua, tests/old_farms.lua, tests/opening.lua, tests/sim.lua; extend tests for conversion, XP pace, migrations with old 0/3/10 physical values, both high physical stats, jobless missing data, unspent points, and existing cat. Save/load twice; no duplicated/refunded points again, no lost perk, no lost pet/quest. Preserve backups, testing mode and real save independence.
- Test on PC/browser and R36 actual device if available; do not claim handheld testing if not done. Readability at square 720, controller-only creation and Skills page, no menu overflow.
- Keep this as a small separate implementation step; update design/current_state and changelog after implementation. No new combat, wardrobe, farming or midgame systems from this brief.
