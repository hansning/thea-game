# Opening cinematic — Going home (revision, 2026-12-24)

> **Built 2026-12-24 (Claude):** six years, the five paintings and the short arrival inside the gate. Hans found the
> opening not convincing enough and left the judgement to Claude, so the words in the game are new and more
> particular than the cards below: the words in data/cutscenes.lua are the ones that count. He also asked that the
> hero doesn't walk the whole way: a boat (the bridge is down), then two days in a horse and buggy, and the driver
> lets them down at the lane. Mum and Dad worked with a powered brace and a powered arm, which the power cut stopped. The names
> are now "the Rewind" (not the Silence) and "E.D.E.N.", which nobody explains. Not built yet: the dog or cat, and the six stats (their own briefs).

Read alongside [first_day_tutorial.md](first_day_tutorial.md) and [character_progression.md](character_progression.md). This is a production brief, not a code change.

## Current build and decision

Claude already implemented the earlier script on main (data/cutscenes.lua, src/cutscene.lua) using five identity-neutral paintings, followed by a scripted walk, fox and raccoon. B (also Start/Select) skips chapters, A advances text; pause offers replay. One painting is loaded at a time. Earlier docs and code say **three years**, including the Spring Supper quest. Hans's newer direction is **5–6 years**; proposed exact canon: six. Confirm six rather than five at implementation, then audit dialogue, diaries, quests (especially Spring Supper), lore and translations for conflicting elapsed-year references. Do not make Spring Supper's independent history six years unless the reference truly means since the Silence. Keep the older implementation history intact in current_state.

The following supersedes PR #276's earlier character-specific art prompts. Character creation has already happened; five paintings work regardless of hero, skin, hair, shirt or name. Reuse the existing art rather than generating eight variants. Only replace a painting if it actually contradicts the selected hero or the new story. The first animal encounter is now the chosen dog or cat in gameplay, not the fox/raccoon in the scripted walk.

**Canon from Hans:** EDEN stopped usable electrical power to save humanity from another AI that wanted to eliminate people. It sacrificed technological civilisation rather than humanity and asked people to heal the world. This is background lore; no EDEN images, flashback, explanation of nanobots or final transmission in this opening. Exact mechanism and parents' deaths remain unstated. Parents were ecological farmers, but pumps, storage, propagation and practical equipment depended on electricity. Their growing area shrank over the years; months of vacancy and neglect explain the farm's condition. The barn fire is existing separate later lore, not a disclosed cause of death.

## Scene list: ~65 seconds at a normal reading pace

All five pictures: full-scene delicate watercolour and fine outlines, muted natural colours, no faces/figures identifying the protagonist, no legible text, no gore, no working electrical equipment. If new art is genuinely necessary: thea_wc2/ComfyUI, docs/style_reference_from_hans.png, square master <=1024 px, quiet lower quarter for captions; export using existing scene workflow. No new painting required for either hero. Spring is Mudpril 1, per data/calendar.lua.

| Target time | Existing picture key | Visual and camera |
|---|---|---|
| 0–13s | going_home/1_city | Modest apartment view over Port Aldery. Unpowered modern city, bicycles, pedestrians/community gardens, cool morning. Gentle push. |
| 13–26s | going_home/2_letters | Worn table, folded letters, family farm memento without identifiable hero; close slow push. |
| 26–39s | going_home/3_last_letter | Open letter on table, quiet room, travel bag; still. Hold after loss. |
| 39–52s | going_home/4_road | Rural road, old poles, fields, hedgerows, spring light. Gentle pan. |
| 52–65s | going_home/5_lane | Familiar lane, stone fence, distant bay, warmer light. Farm not fully revealed. Gentle push. |

### Exact text cards, in order

01 — Port Aldery
- It's been six years since the Silence. Six years without electricity.
- We learned to get by in the city. But it never got much easier.

02 — Letters from home
- Dad wrote that the farm was getting harder to manage without power.
- They grew a little less each year. Mum always told me not to worry.

03 — The last letter
- Then another letter came from Bramblewick.
- Mum and Dad were gone.
- I'd been thinking of leaving the city. Now I knew where to go.

04 — The road
- I packed what little I had and started walking home.
- Out in the Harrows, life had always moved a little slower.

05 — Almost home
- I wasn't sure what I'd find there. Or what I'd do when I arrived.
- But for the first time in a long while, I felt like I was going somewhere.

## Gameplay handoff (replace current long walk)

Fade to the actual farm, selected hero standing just **inside** the gate on a safe reachable tile (derive from current map/gap, don't hard-code stale coordinates). Brief 2–3 second camera reveal, then follow the hero and release control. First thought: "Well... here I am. It's a little more overgrown than I remember." Optional burnt foundation inspection: "The barn can wait. I'm not ready to look at it." No fox or raccoon cutscene; first pet discovery occurs through the tutorial, and other wildlife appears naturally later. Preserve actual map, don't fabricate a farm backdrop. Proposed total normal cinematic 65–75s, including handoff; no rigid reading deadline.

Use existing picture/tell/fade/chapter steps; no new cinematic engine. Current main.lua playIntro onDone puts player at map.startX/Y; deliberately align destination with new gate arrival on completion AND skip (don't leave player outside or teleport from reveal to porch). Replay restores original position, facing, scene and all state; never starts tutorial again, changes companion, grants XP or items. Preserve two-stage skip only if chapter adds value; one skip to playable arrival is preferred. Test skip from every shot, absent art, replay from another location, background/focus, both heroes and custom names. Use actual on-screen readable fonts, wrap and advance; offer reading hold if existing control can support it without new complexity. Timing is approximate, not enforced text removal.

Sound direction only: quiet city footsteps/bicycle bell, paper rustle, wind, birds in the countryside; space after the loss. Existing game is silent in implementation note; do not add audio or delay onboarding for it. No art, audio or code generated by this brief.

## Scope and acceptance

- Both existing heroes see identical coherent first-person text, regardless of custom look/name.
- No close-up protagonist art to mismatch customization; no parent's death shown, EDEN not revealed.
- Opening and playable handoff feel continuous; no animal encounter before selected starter, no long scripted movement.
- Verify runtime time on PC and R36; B/A work and reading is comfortable at 720x720; no new texture residency or shaders.
- Reconcile updated lore in design/current_state when Claude implements, not in this documentation PR.
