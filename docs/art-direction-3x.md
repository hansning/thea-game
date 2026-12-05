# Thea visual direction — 3× illustrated adventure

**Status: approved direction from Hans, 2026-12-04.** This supersedes the former 16-bit pixel-art treatment as the target for new and replacement art. It does not authorise a rewrite of gameplay systems or a change to world coordinates.

## Creative target

A colourful, expressive, hand-drawn adventure-anime look with the warmth, clarity, humour and sense of discovery associated with classic 1990s fantasy RPG illustration and *Chrono Trigger*. Use those works as broad mood references only. All characters, creatures, locations and designs must be original; do not reproduce Akira Toriyama's distinctive character designs or copy any existing game's assets.

Thea should feel like a living illustrated world rather than a collection of tiny pixel icons:
- Strong, readable silhouettes and expressive faces; character acting should carry emotion even at handheld viewing size.
- Confident, clean contour lines with varied line weight; dark warm outlines, not uniformly thick black borders.
- Clear cel-shaded forms with a small number of deliberate shadow planes, plus restrained environmental colour bounce.
- Rich, warm colour with more range than the former 42-colour palette. Keep the Prince Edward County earth/plant/water identity, but allow skin, fur, fabric, flowers, sky and seasonal colours to feel vivid.
- Organic, slightly exaggerated shapes and charming imperfections. Avoid sterile vector art, photorealism, gritty realism, glossy 3D rendering, cyberpunk and excessive gradients.
- Animation should favour readable poses, anticipation, follow-through and personality over tiny pixel-level changes.

## Resolution and coordinate contract

- Draw new source art at **3× the former art dimensions**: a former 24×24 tile-sized cell becomes 72×72; Thea's former 24×48 frame becomes 72×144.
- Keep the simulation grid at 24×24 world units and keep the isometric ground diamond at 32×16 screen units unless Claude identifies a measured renderer reason to change it. Art resolution is not world resolution.
- Keep collision on the existing world-space feet/footprint. Store sprite anchors in source pixels and scale consistently; a former (12,22) tile anchor maps to (36,66) in a 72px frame.
- Do not enlarge the world canvas or change camera zoom merely because source textures are larger. Claude should verify the full draw path, texture filtering, camera scale and memory use on the 720×720 / 1 GB R36 Max target.
- Render illustrations with smooth edges where appropriate. The old fully-solid-pixel/no-antialiasing rule is retired for this art direction. Avoid blur, noisy texture and costly runtime effects; bake most illustration shading into source art.

## Palette and lighting

The 42-colour palette is no longer a hard limit for illustrated source art. Keep its existing named colours as a useful foundation, then propose a curated expanded palette (rather than inventing colours ad hoc in every sprite). Preserve the warm dark outline family and the established top-left key-light convention for assets unless a scene's actual sunlight calls for directional lighting. The in-game sun still moves east-to-west, left-to-right; environmental light and cast shadows should continue to respond to time of day.

## Asset families and migration order

Treat the entire visual language as one system: Thea and NPCs; wildlife; trees and crops; ground and terrain; buildings and farm objects; tools and items; effects; menus, icons and typography. Existing screenshots/contact sheets are references to the current state, not target-quality examples.

Recommended migration:
1. Establish a style bible and a small vertical-slice sheet: Thea (front/back/side and walk/idle), one mature tree, the barn cat, and one ground/terrain sample.
2. Test those at actual 720×720 handheld scale and in the current isometric scene. Confirm line weight, silhouette readability, colour, anchor behaviour and performance.
3. Update the central generation pipeline and all sprite guides. Avoid maintaining two competing styles.
4. Regenerate/replace the remaining sprite families in coherent groups, updating the contact sheet and documenting every asset.
5. Only then retire the old art and palette restrictions from the canonical project docs.

## Runtime and integration constraints

- LÖVE 11.5 / browser compatibility mode and the R36 Max remain the target.
- Keep source art sizes modest; avoid huge texture atlases and expensive shaders. Prefer pre-rendered cel shading and simple sprite batching.
- Preserve transparent backgrounds, stable asset names where practical, frame metadata and ground anchors.
- Claude owns renderer, generator, integration, tests and performance verification. This document is the approved visual direction and migration brief, not a claim that the renderer has already been updated.

## Originality and reference discipline

Use “classic adventure anime” as a description of broad visual qualities, not as an instruction to imitate a living or deceased artist's exact style. Do not use Toriyama's character designs, poses, linework signatures or copied compositions. Thea's cast and world need their own visual identity.
