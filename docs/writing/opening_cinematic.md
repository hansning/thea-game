# Opening cinematic: Going home

> **Built 2026-12-24 (Claude).** ChatGPT's script, kept word for word below. What the game does differently:
> three years without power, not six (the settled lore and the Spring Supper task already say three); nobody's face
> or figure in the paintings, because the hero can be Thea, Leo or the player's own; it leads into the
> walk up the lane with the fox and the raccoon; no sound yet, because the game has none.

Draft for Hans's approval and local art generation. Target 65 seconds; five still paintings, no voice acting required. Replaces the narrative of the existing intro only after approval. First-person thoughts, not an omniscient history lesson.

## Shared art direction
Use thea_wc2 in ComfyUI and docs/style_reference_from_hans.png. Painted storybook watercolour, fine delicate outlines, muted natural colours, paper texture, restrained expressions. Match the established Thea character reference and clothing across shots; travel backpack in shots 4–5. Full scenic illustrations, not cut-out sprites; cinematic perspective permitted for these non-gameplay images. Generate square 1024×1024 masters, compose for 720×720 display with lower quarter quiet enough for a separate text overlay. No lettering, subtitles, logos, frames, gore, glowing electronics, or AI imagery. Early spring in rural scenes (confirm against existing start date). No depiction of parents' deaths.

## Shot 01 — Port Aldery | 00:00–00:13
Asset: intro_01_city.png
Art prompt: View from a modest upper-floor apartment over a modern Canadian city six years without electricity. Unlit buildings, idle tram tracks, pedestrians, bicycles, a small community garden. Cool overcast morning, signs of ordinary life, not a ruined war zone.
Text cards:
- It's been six years since the Silence. Six years without electricity.
- We learned to get by in the city. But it never got much easier.
Camera: slow 3% push toward street. Sound: footsteps, bicycle bell, distant voices; sparse piano begins.

## Shot 02 — Letters from home | 00:13–00:26
Asset: intro_02_letters.png
Art prompt: Worn wooden table beside apartment window, several folded handwritten letters (marks indistinct), small old family photograph of Thea with her parents on a thriving vegetable farm, empty cup. Soft grey daylight, intimate composition.
Text cards:
- Dad wrote that the farm was getting harder to manage without power.
- They grew a little less each year. Mum always told me not to worry.
Camera: gentle push toward photograph. Sound: paper rustle, wind.

## Shot 03 — The last letter | 00:26–00:39
Asset: intro_03_last_letter.png
Art prompt: Thea seated beside the same window holding an opened letter, face in three-quarter profile, subdued grief, quiet room, a packed bag not yet closed. No readable writing. No tears exaggerated.
Text cards:
- Then another letter came from Bramblewick.
- Mum and Dad were gone.
- I'd been thinking of leaving the city. Now I knew where to go.
Camera: still. Music recedes for second card; hold a moment of silence.

## Shot 04 — The road | 00:39–00:52
Asset: intro_04_journey.png
Art prompt: Thea walking away from viewer on a quiet country road, backpack, abandoned utility poles, hedgerows, distant fields and bare deciduous trees beginning to bud. Soft spring light breaking through clouds, natural Ontario-inspired countryside. No vehicles in motion.
Text cards:
- I packed what little I had and started walking home.
- Out in the Harrows, life had always moved a little slower.
Camera: gentle pan along road. Sound: footsteps, wind, first birds; music warms.

## Shot 05 — Almost home | 00:52–01:05
Asset: intro_05_arrival.png
Art prompt: Thea at a bend in a familiar rural lane, old stone fence, early spring grass, distant glimpse of harbour water and the Wick's countryside. Warm restrained morning light. Farm itself hidden beyond bend; do not invent farm layout.
Text cards:
- I wasn't sure what I'd find there. Or what I'd do when I arrived.
- But for the first time in a long while, I felt like I was going somewhere.
Camera: slow push down lane; dissolve into existing playable arrival. Sound: birds and wind carry into gameplay.

## Assembly notes for Claude
- Reuse existing intro system; inspect current start location and date before implementation. No new cinematic engine.
- Timings are targets, not reading deadlines. Allow advance, pause/hold for reading and skip using existing input conventions. Keep text at established readable HUD size, separate from paintings; wrap on square display.
- Keep only current/next painting resident where practical; use game-sized exports within existing art budget. No video, shaders or custom animation required.
- Do not reveal the farm until gameplay; retain existing farm geometry and burnt barn foundation. Do not connect the barn fire to the parents' deaths without approval.
- EDEN, rogue AI and nanotechnology stay offscreen. The new background supersedes the older Mother Earth premise in conversation; reconcile docs/design.md separately after approval, not in this writing PR.
- The Silence, six years, five shots, exact narration and early spring art are proposed production choices. No art or code generated by this document.
