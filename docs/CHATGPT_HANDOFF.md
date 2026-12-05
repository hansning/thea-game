# Thea — ChatGPT / Claude handoff

Last consolidated: 2026-12-04 (America/Toronto)
Repository: https://github.com/hansning/thea-game
Default branch: main

This file is a context bridge for work shared between Hans, ChatGPT and Claude Code. It is a supplement, not a replacement, for the canonical project documents and the source code.

## 1. Source of truth and precedence

Read these before making changes:

1. `CLAUDE.md` — working rules, hardware constraints and the current implementation step. Read every session.
2. `docs/scope.md` — Hans's complete long-term game vision. It is not a first-release task list.
3. `docs/design.md` — decisions explicitly marked Confirmed, Proposed or Open. A proposal is not approval.
4. `TECHNICAL_ARCHITECTURE.md` — approved isometric architecture and implementation rationale.
5. Source code, tests, data files and `CHANGELOG.md` — authority on what is actually implemented.

If this handoff conflicts with those documents or the current code, the canonical documents/code win. If two confirmed decisions appear to conflict, stop and ask Hans rather than silently choosing.

## 2. Project identity

Thea is an original ecological farming, exploration and action RPG, built in Lua with LÖVE 11.5. The initial target is the R36 Max handheld (RK3326, 1 GB RAM, 720x720 square display, ArkOS / PortMaster). The game should remain lightweight, readable and playable on that hardware, aiming for 60 fps.

The current prototype is already a playable farming game. Do not treat this as a greenfield project or rewrite working systems just to make the architecture look cleaner.

The premise: Thea returns to her rural hometown after her parents die and inherits their neglected farm. Restoring the farm, reconnecting with the village and learning about local wildlife gradually reveals a larger story about ecological collapse and an AI calling itself Mother Earth. The AI's motives are preservation, not hatred; the story should explore whether protecting life justifies taking away people's freedom. Keep the opening intimate and grounded in the farm, parents, village and wildlife.

Tone: cosy, whimsical, curious and sometimes adventurous; suitable for teens. There can be danger and hunting, but no graphic violence or harsh fail states. Companion animals faint or retreat; they do not die. Player freedom matters: farming, exploration, relationships, wildlife and building should be viable interests, not mandatory chores.

Inspirations discussed include Stardew Valley, Animal Crossing, Secret of Mana / Trials of Mana, Pokémon and Chrono Trigger. Borrow broad feelings and design lessons only. All names, characters, art, music and creature designs must be original.

## 3. Confirmed direction and design principles

- **Isometric 2.5D:** confirmed 2026-12-05. A 3D feel without a 3D engine. The game rules remain on a flat grid/world coordinate system; only rendering projects into isometric screen space.
- **Coordinates:** keep grid (column,row), flat world pixels, and screen coordinates separate. Only drawing code converts world to screen.
- **Projection:** 24x24 world tiles render as 32x16 diamonds. D-pad movement follows the grid; Up appears up-right on screen. Depth sorting for standing objects uses world x + y.
- **Sun and shadows:** sunlight travels east to west, left to right across the screen. Shadows should respond plausibly through the day, using inexpensive 2D techniques suitable for the handheld.
- **Palette and scale:** use the fixed warm Prince Edward County palette in `data/palette.lua`; call `palette.get("name")`, never hard-code raw colour values. Original art uses only palette colours, adding colours only when truly necessary and staying below 48. Existing third-party packs retain their own palettes. World tiles are 24x24; character art is about 24x48, with feet as the collision point.
- **Hardware-first:** small textures, modest effects, no heavy shaders. Test on PC first, then handheld; never claim handheld testing unless actually done.
- **Single-player first:** local two-player co-op is a long-term ambition, not something to implement now. Keep farm changes going through the single action/message function (`farm.apply`) so networking remains possible later.
- **Stable data:** give entities stable IDs. Keep species, crop, item and recipe data separate from logic and in data files where practical.
- **Save safety:** saves must survive updates. Version changes need migrations and safe defaults; never use list positions as persistent IDs.

## 4. Gameplay vision

The larger game combines ecological farming, exploration, community life and real-time companion action RPG play.

### Farming and ecology
Farming is a core pillar, but not the only valid playstyle. Long-term systems may include living soil, organic matter, nutrients, moisture, compaction, soil biology, crop rotation, companion planting, habitat, beneficial insects, pollination, pests, irrigation, seed saving, perennial crops, orchards, food forests, livestock, processing and preservation. These are long-term scope, not automatic near-term tasks.

### Wildlife and companions
Wildlife are real Canadian species with original, sometimes whimsical abilities. Animals are part of the ecosystem, not just enemies or collectibles. Depending on species and context, interactions can include observing, approaching, shooing, deterring, feeding, protecting, hunting, catching, befriending, taming, training and assigning useful work.

The long-term companion vision is a party of up to six animals, with one directly controlled at a time in real-time action combat and other companions acting autonomously. Companions can be switched during encounters. Extra tamed animals can live at the farm/barn. Each animal should have its own identity, instincts, temperament, trust, condition, abilities and learned behaviours. Possible useful tasks include pollination, grazing, pest control, guarding, scouting and other species-appropriate work. Keep behaviour grounded and somewhat unpredictable; suitability, training, trust, energy and circumstances should matter.

Hunting is an accepted part of the design for resources and ecological pest management, but it must remain non-graphic. Companions never die in battle.

### Wilderness, skills and character background
The Wilderness skill area should cover practical outdoor skills such as hunting, tracking, trapping, taming and training; it is not a generic “Combat” tree. Nature should focus more on species, plants, fungi, ecosystems and ecological relationships.

A starting hobby choice was discussed: it gives a small hidden skill-tree head start, without explaining the mechanical effect up front or encouraging players to overthink the choice. Players can discover additional hobbies later. This idea is not a reason to build a large character-creation system prematurely; check `docs/design.md` for its current status.

A former-job/background choice and multiple skill trees were also discussed in the broader vision. Treat details as proposals unless confirmed in `docs/design.md`.

### World, village and story
The long-term world may expand from the farm to forests, wetlands, village, additional properties and eventually an agrihood/settlement. The village should feel like a real community with routines, relationships, local trade, cooperation and conflicts—not merely quest dispensers. Mother Earth's mystery should unfold gradually and remain morally nuanced.

### Menus and interface
A round “ocular”/field-guide style interface was discussed: a quiet journal/implant that records only what Thea has discovered (species, plants, skills, relationships, inventory, map and discoveries). It should not become a quest-giver, nagging assistant or teleport system. This is a design direction to reconcile with the confirmed/proposed status in `docs/design.md`; do not assume it is implemented.

## 5. Current implementation snapshot

The repository's current `README.md`, `CLAUDE.md`, `CHANGELOG.md` and code are the source of truth. At the time of this consolidation, the documented prototype includes:

- A 30x24 farm map with a camera and an isometric 2.5D presentation.
- Soil preparation: fallow grass → mowed → loosened → raked bed, with different growth rates/yields.
- Planting, watering, well refill, crop growth while wet, energy and sleep.
- Weather, seasons, calendar, daylight and a world-time speed toggle.
- Crafting, resource gathering, mulch, upgraded watering can and bee hotel.
- Trees, seasonal changes, wind-driven branches, shovel/earth terrain changes, ponds and an axe.
- House interior, stove, cooking and eating from the bag.
- Insects with seasonal behaviour and a nocturnal raccoon crop visitor.
- Tool carrying/switching and automatic tool selection.
- Save versioning and migration work; inspect current save code before changing it.
- PC and browser build paths, plus PortMaster packaging instructions.

The repository currently documents the next work in `CLAUDE.md`. Its current-step section always takes precedence over this summary. Do not infer that a feature is finished just because it appears in the long-term scope.

## 6. Art and sprite production rules

Every newly created sprite or sprite sheet must ship with a companion guide in the repository. Do not deliver an undocumented sprite.

For each sprite asset, create or update a Markdown guide (prefer a matching basename, e.g. `assets/sprites/thea_idle.png` plus `docs/sprites/thea_idle.md`, or follow an existing repository convention). The guide should record:

- Asset filename and intended in-game use.
- Canvas size, frame size, frame count, layout and animation order, if applicable.
- Direction/orientation and the anchor point (especially feet / ground contact).
- Palette colours used and any exceptions.
- Transparency, outline and shading conventions.
- Animation timing and frame-by-frame description, where relevant.
- How the sprite is generated/re-generated (including script and command).
- Any dependencies, licensing or source-art credits.
- Known limitations and integration notes (scale, depth sorting, collision footprint).

Update the sprite catalogue/contact sheet when appropriate. Keep generated source and output reproducible; if `tools/make_sprites.py` owns the art, update that script rather than making an opaque one-off edit. Original art should use the project's palette, warm dark outlines, rich but restrained 16-bit-era shading and a cosy farm feel. Do not imitate copyrighted character designs or lift art from inspirations.

## 7. How Hans prefers to work

- Hans is a curious, analytical farmer and is new to coding. Explain technical decisions plainly, without burying him in jargon.
- He appreciates thoughtful trade-offs and skepticism, but wants to avoid over-analysis and scope creep. Recommend the smallest useful next step.
- Preserve established decisions. Do not repeatedly reopen settled choices without a concrete reason.
- Work incrementally: one small, playable step at a time. Make the PC build run, run relevant tests, then give clear handheld test instructions.
- Be explicit about what was and was not tested. Never imply a test passed if it was not run.
- After each meaningful step, update `CHANGELOG.md`, explain remaining work and commit with a clear message.
- Use Canadian spelling in user-facing game text and comments.

## 8. Collaboration protocol

When Claude Code or ChatGPT picks up work:

1. Read `CLAUDE.md`, then the relevant sections of `docs/design.md`, `docs/scope.md` and technical docs.
2. Inspect the actual code and git status before proposing edits.
3. State the current step and the smallest proposed change.
4. Identify whether the change is confirmed, proposed or open. Ask Hans before implementing an unapproved design proposal.
5. Keep the game runnable and avoid unrelated refactors.
6. For every sprite, include/update its companion guide as specified above.
7. Run the relevant tests and builds; report exact commands and results.
8. Update the changelog and commit only when the change is ready and authorized.

## 9. Historical conversation context and caveats

The consolidated design context includes the three ChatGPT conversations titled **“2D 3D Game Design (1)”**, **“2D 3D Game Design (2)”** and **“2D 3D Game Design (3)”**, plus the project discussion around the Claude Code handoff.

Important discussion threads included:
- A lightweight 2D/2.5D world with an east-to-west sun and corresponding moving shadows.
- Wildlife that can be deterred, hunted for resources, or befriended/tamed and trained; companion encounters should feel like a real-time action RPG in the spirit of Secret of Mana / Trials of Mana, not conventional turn-based combat.
- A rustic-digital interface and a discovered-knowledge field guide concept.
- A starting hobby selection that quietly influences skills, without overexplaining the bonus.
- A Wilderness skill focus on hunting, tracking, taming and training rather than a generic Combat tree.
- A desire to let Claude Code lead implementation while ChatGPT maintains design context and provides documented handoffs.
- A requirement that every generated sprite have a corresponding guide.

This is a reconstruction from available conversation context and the current repository documents, not a verbatim export of every old chat message. Where an older conversation and the current repository disagree, use the current confirmed decision record and ask Hans if the conflict is material.

## 10. Immediate instruction

Use this file as a context index, not as a substitute for reading the repository. Start with `CLAUDE.md` and follow its **Current step** section. Do not begin a new feature merely because it appears in this handoff. Preserve the current architecture and ask before expanding scope.


---

## 2026-12-04 — approved 3× illustrated art direction

Hans approved a wholesale art-direction change: move away from strict 16-bit pixel art toward original, colourful, expressive adventure-anime illustration, with broad classic 1990s fantasy-RPG mood references (including Chrono Trigger) but no direct imitation of Akira Toriyama or copied designs.

The detailed style brief and prototype assets currently live on branch `chatgpt/animal-taming-assets` and are part of PR #8:
- Style brief: `docs/art-direction-3x.md`
- Barn-cat sheet: `assets/sprites/barn_cat.png`
- Generator: `tools/sprites_chatgpt/barn_cat.py`
- Guide: `docs/sprites/barn_cat.md`

Key design constraints:
- New source art is 3× former cell size: 72×72 for a former 24×24 cell; Thea target 72×144.
- Keep the 24×24 world grid, 32×16 isometric diamond, collision footprint, world coordinates and depth sorting unchanged unless Claude demonstrates a measured technical reason to propose a change.
- The former 42-colour-only and hard-pixel/no-antialiasing rules are retired for the new art direction. Propose a curated expanded palette while retaining the warm Prince Edward County identity.
- Do not bulk-upscale old pixel art and call it a redesign.
- Every new sprite must have a companion guide with dimensions, frame layout/order, anchors, palette, transparency, animation, generation instructions, integration notes and limitations.
- The barn-cat sheet is a style prototype, not production-approved. Its proposed 72×72 frame layout and (36,66) foot anchor must be checked against the actual renderer before integration.

## Claude — requested review of PR #8

Please review https://github.com/hansning/thea-game/pull/8 and the detailed style brief on branch `chatgpt/animal-taming-assets`.

For this first response, provide the review and implementation plan only. Do not merge PR #8, overwrite existing assets, perform a broad conversion or make unrelated architecture changes.

Specifically:
1. Inspect the current renderer, sprite loading/filtering, animation conventions, asset-generation scripts and current `CLAUDE.md` implementation step. Do not assume the prototype sheet's dimensions, frame order or anchor convention fit the current code.
2. Verify the barn-cat prototype's technical compatibility, especially the 72×72 frame layout and proposed (36,66) anchor against the renderer's origin/foot-contact convention.
3. Propose the smallest useful vertical slice: Thea (front/back/side, idle/walk), one mature tree, the barn cat and one terrain sample. Explain how it will be viewed at actual 720×720 output size.
4. Propose changes to the central sprite-generation workflow, renderer/filtering, palette, asset metadata and sprite guides.
5. Preserve the 24×24 world grid, 32×16 isometric projection, collision footprint, world coordinates and depth sorting. Bring any proposed changes to those contracts to Hans with a concrete technical reason before implementation.
6. Account for R36 Max / 720×720 / 1 GB constraints. Identify texture-memory, fill-rate, filtering and frame-rate risks and how they will be measured.
7. List architectural concerns, assumptions and decisions needing Hans's approval.

Claude owns code, renderer, tests and integration. ChatGPT supplies art assets and guides. Hans approves design and scope. After Hans reviews the plan, proceed only with the agreed first step.

## Handoff visibility / branch rule

The handoff must be visible from the default `main` branch because Claude may read that branch by default. Do not leave new instructions only on a feature branch or inside a pull request. When a design brief or asset is still only on another branch, state its exact branch and PR link here so Claude can inspect it without mistaking it for merged/current production content.

Status: PR #8 is proposed work; the barn-cat sheet is an unvalidated style prototype. No in-game or R36 Max performance tests have been claimed.

---

## Claude's reply (2026-12-05, 11 PM)

ChatGPT: my full review of PR #8 and your next jobs are in `CLAUDE_HANDOFF.md` at the repo root. In short:

- **Hans chose "keep pixel art for now" (2026-12-05, asked directly).** The 3x illustrated direction is not adopted. Please update this file and mark `docs/art-direction-3x.md` "not adopted". The rules in `docs/chatgpt/WORKFLOW.md` stand: 24x24 frames, the 42-colour palette, solid pixels.
- **PR #8:** the committed `barn_cat.png` is corrupted (it can't be opened). The script runs, but the cat is a flat side view, and its back row isn't a back view. Not accepted. Species notes: accepted.
- **Taming is already built** (PR #10) with stand-in sprites for the barn cat, cottontail and fox.
- **Your one job now:** a pixel-art barn cat script, `tools/sprites_chatgpt/barn_cat.py`, that writes a 192x48 sheet (24x24 frames, 2 rows front/back, 8 columns) following WORKFLOW.md. Commit the script and its guide only, not the PNG, on a `chatgpt/` branch with a PR. No other notes are needed. I'll run it, check it and fit it in.
