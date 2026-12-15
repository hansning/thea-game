# Thea Art Guide
## Ethereal woodblock pixel art

**Status:** Approved art direction, 2026-12-05  
**Owner:** Hans  
**Art production:** ChatGPT  
**Implementation and in-game review:** Claude Code

This guide establishes the visual direction for original Thea art. It supersedes the older generic description of “rich 16-bit-era shading” where the two differ. It does not change game mechanics, projection, sprite dimensions, anchors, palette limits or hardware requirements.

## Direction update — approved by Hans, 2026-12-06

The approved target is now a **painted, illustrated world**, not pixel art. The older pixel-art sections below describe the previous direction and are superseded wherever they conflict with this update. Section 10, **Technical limits (Claude)**, remains Claude-owned and must not be edited by ChatGPT. Claude must revise that section before production assets are integrated.

### Painted-world visual language

- **Flat pigment first:** broad, calm areas of colour with restrained watercolor variation inside them. Avoid glossy 3D lighting, painterly over-rendering and heavy texture.
- **Elegant ink contours:** expressive, varied line weight; fine contours around important forms, selectively broken or omitted where forms meet atmospheric backgrounds. Avoid thick cartoon outlines.
- **Ukiyo-e composition:** flowing organic contours, asymmetry, deliberate negative space, layered depth, mist bands, rhythmic clouds and strong graphic silhouettes.
- **East Asian watercolor influence:** subtle pigment blooms and paper-like warmth may inform concept art and, if the renderer supports it, production materials. Keep gameplay objects legible.
- **Ontario remains the setting:** Prince Edward County farms, limestone, maples, lakeshore, local wildlife and practical rural architecture. Asian influence comes through composition, ink, pigment, craft and selected architectural details, not transplanted Japanese scenery.
- **Organic silhouettes:** no boxy terrain, square bushes, repetitive round tree crowns or Minecraft-like terraces. Use irregular banks, flowing meadow edges, natural hedgerows and layered slopes.

### Animation and movement

Hans's clarified principle: **chunky, deliberate animation with high action specificity. Smoothness is not the goal; readable, distinctive motion is.**

- Prefer a small number of strong, intentional poses and clearly timed holds over fluid in-between animation. Stepped timing, held poses and abrupt pose changes are welcome when they make the action feel tactile and deliberate.
- Tool use must be individually designed. Do not reuse one generic "reach" or "swing" animation for every tool. Thea's broadfork action should show the distinct two-handed planting, levering and weight shift of a broadfork; watering should show the can's lift, tilt and pour; shovel work should show a different grip, digging angle, push and lift. Hoeing, harvesting, chopping, fishing and other actions likewise need their own recognisable pose sequences.
- Design animations around the physical mechanics of the action: hand placement, grip, tool orientation, body lean, foot stance, contact point, effort and recovery. The silhouette should identify the action even without seeing the tool sprite.
- Characters and animals should have specific locomotion and behaviour poses too, but do not add frames merely to make motion fluid. A few well-observed poses with purposeful timing are better than many generic in-betweens.
- Animation may be intentionally stepped or held. Do not add automatic tweening, interpolation or extra frames solely to smooth pose changes. World-position movement and animation timing are separate design decisions; neither needs to be made artificially smooth at the expense of the desired chunky feel.
- Claude should implement pose selection and timing so each action can have its own sequence, duration and holds, within the handheld budget. The runtime must support tool/action-specific animation states rather than a single generic action animation.

### Production status

The former pixel-art queue is paused. Do not create new pixel-art versions of those requests. Once Claude updates the technical limits and gives the painted asset specification (formats, alpha, dimensions, atlas/layout, animation timing and memory budget), ChatGPT will resume with the smallest useful production test set.

## 1. The visual north star

Thea should feel like a living Japanese woodblock landscape translated into expressive, high-resolution pixel art: quiet, tactile, botanical, atmospheric and faintly enchanted.

The reference is the *visual language* of Japanese woodblock printing, especially the compositional clarity, carved contours, layered colour planes, asymmetry, negative space and weather. Do not copy a specific print, artist, character, composition or recognisable copyrighted work. Thea's world, characters, plants and animals remain original and rooted in Prince Edward County, Ontario.

Think:
- A maple tree whose crown is shaped by wind, not a generic round lollipop.
- A distant treeline fading into a few calm bands of mist.
- Reeds and grasses that bend in a shared breeze.
- A fox or rabbit with a clear, elegant silhouette and a few deliberate fur marks.
- Clouds, rain, snow, leaves and petals treated as graphic forms with rhythm and direction.
- A farm that feels peaceful and lived-in, with small moments of wonder rather than constant visual effects.

The mood is **wispy and ethereal, but never vague**. Important objects must remain immediately readable during play.

## 2. Pixel-art translation

This is not a texture filter. Build every object from intentional pixel shapes.

- **Silhouette first.** At native size, the object must read before its internal detail is visible. Species and object identity come from shape, proportion and posture, not colour alone.
- **Carved contours.** Use a warm, dark 1-pixel outline, normally `ink`. Contours should feel deliberate and slightly organic, not mechanically uniform. Keep the outline closed enough for readability; selectively soften or omit it on distant atmospheric forms.
- **Three value steps.** Use a shadow, middle tone and light tone from the existing palette. Light comes from the top-left. Highlights should describe form and material, not become scattered decoration.
- **Broad colour planes.** Prefer a few confident, interlocking areas over gradients, noisy dithering or dozens of tiny highlights.
- **Woodcut marks.** Use sparse, directional notches, short hatch marks and small carved gaps to describe bark, fur, feathers, leaves, stone and woven materials. Marks follow the form. Never lay generic stripes over everything.
- **Organic irregularity.** Natural edges can be gently uneven. Avoid perfect circles, repeated identical blobs, evenly spaced dots and obvious procedural patterns.
- **Negative space.** Leave breathing room between branches, leaves, stems, limbs and distant landscape layers. Do not fill every transparent pixel.
- **Pixel discipline.** Use crisp integer-aligned pixels and nearest-neighbour scaling. No blur, anti-aliasing, soft alpha, subpixel strokes or post-generation smoothing.

## 3. Atmosphere and the ethereal quality

Use atmosphere through composition and restrained shape language, not fog effects that obscure the game.

- **Mist:** distant layers become simpler, paler and lower contrast. Use a small number of flat palette-colour bands or overlapping silhouettes; no translucent gradients are required.
- **Bokashi-inspired transitions:** where a print-like fade is useful, build it from two to four deliberate horizontal or shaped colour bands, optionally with sparse, ordered pixel breaks. Do not use a continuous RGB gradient.
- **Wind:** let grasses, leaves, branches, cloud edges and loose fabric share a subtle directional flow. Wind should be visible in silhouettes, not just particle effects.
- **Weather:** rain can use fine diagonal strokes; snow can use sparse flakes and soft banks; falling leaves and petals should have distinct silhouettes and restrained counts.
- **Distance:** reduce detail and contrast with depth. Foreground objects can carry more texture and darker contours; distant trees and hills should resolve into calm graphic shapes.
- **Light:** retain the game's east-to-west, left-to-right sun movement. Art can suggest changing warmth with palette choices, but dynamic lighting and shadows remain renderer responsibilities unless an asset specifically requires baked shading.

Do not add bloom, glow halos, heavy paper noise, film grain or shader-dependent effects. The handheld must carry the atmosphere through art alone.

## 4. Palette

Use only named colours from `data/palette.lua` for original art. Read the palette in the generator; do not duplicate raw RGB/hex values in sprite scripts. Do not add colours without Hans's approval, and keep the total palette below 48.

The existing warm Prince Edward County palette is the game's interpretation of printmaking ink and pigment:
- `ink`, `bark`, `driftwood`, `limestone`, `sand_light`, `cream` for outlines, paper, stone and neutrals.
- `grass_dark`, `grass`, `grass_light`, `leaf_dark`, `leaf`, `sprout` for vegetation.
- `lake_dark`, `lake`, `lake_light`, `sky` for water and atmosphere.
- `wheat_dark`, `wheat`, `wheat_light`, `lavender`, `lavender_light`, `grape_dark`, `grape` for seasonal and floral accents.
- Existing soil, wood, barn, crop and creature colours remain available for their materials and identities.

Do not force every scene into blue-and-beige or a stereotyped “Japanese” palette. Thea's palette is local to its setting. Use colour contrast and warm/cool relationships with restraint.

## 5. Shape language by asset type

### Trees and vegetation
- Design each species from its real growth habit: crown spread, branch structure, trunk proportion, leaf mass, bark and seasonal state.
- Tree silhouettes must differ at a glance. Avoid repeated round crowns on identical trunks.
- Broadleaf crowns should be assembled from connected, irregular masses that read as one canopy, with occasional negative-space notches. Do not make them look like separate circles glued together.
- Keep trunks slim and species-appropriate. Branches belong behind foliage in leafy seasons; do not draw branch ribs across the canopy.
- Winter branches are fine, unoutlined 1-pixel structures with a few natural forks, not thick bundled brooms.
- Conifers need their own structure: shelf-like pine boughs, drooping hemlock tips, narrow cedar columns, and seasonally correct tamarack.
- Meadow plants should have recognisable stems, leaf arrangements and flower heads. Let grasses lean with the wind.

### Animals
- Preserve believable anatomy, species-specific proportions and readable posture, with a gentle degree of stylisation.
- Use large, clear masses for body, head, legs, tail, ears, wings and muzzle. Details such as eyes, whiskers, feather marks and fur texture are accents.
- Do not make every animal equally round or equally cute. A fox, rabbit, cat, duck, sheep and guardian dog need distinct silhouettes and centres of gravity.
- Keep expressions warm and understated. No oversized anime eyes or generic mascot faces.
- Use the same light direction and warm contour language as the environment.

### Crops, flowers and small objects
- Botanical accuracy should guide leaf shape, growth habit, flower and fruit placement.
- Keep harvestable parts obvious at native size.
- Use a small number of woodcut-like marks to describe leaf veins, bark, woven fibres or ceramic surfaces.
- Avoid decorative hatch marks that compete with interaction cues.

### Buildings and props

#### Architectural identity: Asian craft × Ontario farm vernacular

Thea's buildings should feel native to rural Prince Edward County while carrying a quiet, coherent influence from Asian domestic and agricultural architecture. The blend is structural and material, not a decorative costume. A building should still read first as a barn, farmhouse, shed, greenhouse, workshop or market building; the Asian influence gives it a distinctive roofline, spatial rhythm, joinery and relationship to outdoor space.

Use the following design vocabulary selectively:

- **Rooflines:** Start with recognisable Ontario farm forms: gable and gambrel barns, simple sheds, pitched farmhouse roofs, lean-tos and practical covered work areas. Introduce restrained Asian influence through gently lifted eave tips, deeper overhangs, layered roof edges, secondary awnings and elegant timber fascia. Keep the roof structurally plausible; avoid turning ordinary farm buildings into pagodas or temple halls.
- **Timber and joinery:** Exposed posts and beams, visible braces, pegged-looking joints, layered lintels and carefully proportioned rafters. Let the construction do the decorating. Use the same timber logic for porches, verandas, covered walkways and outdoor work bays.
- **Walls and materials:** Ontario board-and-batten, weathered siding, fieldstone foundations, painted timber and corrugated metal can sit alongside timber screens, lattice panels, sliding doors and occasional clay or wood roof tiles. Materials should look locally repairable and farm-practical, not pristine or luxurious.
- **Thresholds and outdoor rooms:** Give buildings useful transitions between inside and outside: deep porches, covered entries, open-sided work shelters, small courtyards, sheltered wash areas and verandas. These spaces should support farm life and create appealing silhouettes in the isometric view.
- **Windows and openings:** Use a mix of familiar sash windows and practical barn openings with selected lattice, slatted shutters, paper-screen-inspired divisions rendered as durable timber/glass screens, or broad sliding doors. Keep openings legible at gameplay scale.
- **Colour and age:** Weathered red, muted ochre, warm timber, limestone, charcoal ink and restrained greens should anchor the palette. Let sun, rain, repairs and age show through a few purposeful marks, not noisy surface texture.

#### Influence by building type

- **Barns:** Ontario agricultural identity leads. Use familiar gable or gambrel massing, large sliding doors, loft openings, stone or timber bases and practical additions. Asian influence can appear in extended eaves, exposed timber framing, a covered side bay or a refined ridge/eave profile. It must remain unmistakably a working barn.
- **Farmhouses and homes:** Allow the strongest Asian influence here: generous verandas, layered eaves, timber screens, sliding doors, interior courtyards or sheltered garden-facing rooms, balanced with Ontario proportions, chimneys, stonework and weather-ready construction.
- **Sheds and workshops:** Keep them modest and utilitarian. Use simple local shed forms with well-crafted doors, overhangs, timber brackets and occasional lattice or slatted ventilation.
- **Greenhouses and propagation spaces:** Prioritise practical glass or translucent panels, timber or metal frames, ventilation and attached potting/work areas. Asian influence should be subtle: roof proportions, screened shade structures and covered transition spaces, not ornamental roof shapes that compromise function.
- **Market, kitchen and community buildings:** These can be the most expressive hybrid buildings: a recognisable farm or rural Ontario structure with a broad welcoming porch, layered roof, open service windows, timber screens and a sheltered gathering edge.

#### Pixel-art treatment

- Build each building from a clear isometric mass first: roof, walls, foundation and openings must separate cleanly at native size.
- Use roof silhouette and timber framing to carry most of the architectural character; avoid tiny decorative motifs that disappear on the R36 Max.
- Roof tiles, siding, stone joints and wood grain should follow the construction direction and be indicated with sparse carved marks.
- Use confident planes and a few material-specific details. Preserve strong value separation for doors, windows, handles and interactive parts.
- Do not texture every surface. Calm areas are part of the composition.
- Avoid literal pagoda silhouettes, torii gates, temple ornament, stereotyped “Asian” flourishes or arbitrary East-meets-West decoration. Draw from practical architectural traditions and craft details instead.

### Landscape and backgrounds
- Compose with overlapping foreground, middle-ground and distant layers.
- Use asymmetry, framed views, diagonal slopes, winding paths, cloud bands and open sky to guide the eye.
- Hills, shorelines, hedgerows and tree lines should have flowing contours and distinct depth layers.
- Keep gameplay ground and interaction spaces uncluttered. Atmosphere belongs around the play space, not on top of critical tile information.

### UI and icons
- Icons should look like tiny carved emblems: one clear silhouette, a restrained interior mark and strong contrast.
- Maintain fast recognition at 16x16 and 24x24. Do not sacrifice legibility for ornament.
- UI panels may borrow paper, ink and print-border motifs, but must remain clean and readable.

## 6. Composition and readability

The game is an isometric 2.5D world with 24x24 world tiles projected as 32x16 diamonds. This guide does not change that projection.

- The ground plane must remain legible; never let decorative contour marks disguise tile boundaries or terrain changes.
- Standing sprites retain their established ground-contact anchors and depth sorting.
- Separate silhouettes from nearby backgrounds with value contrast, not a thick black outline.
- Keep important interaction targets visually distinct from scenery.
- Detail density should be highest on the player, nearby animals and interactable objects, and lower in distant scenery.
- At the R36 Max's 720x720 display and target scale, avoid details that collapse into flicker or noise.

## 7. Production rules

These are mandatory for all new original sprite work unless Hans approves an exception.

1. Before each art job, read this guide and the newest entries at the bottom of `docs/AI_HANDOFF.md`.
2. Inspect relevant existing assets at native size. The barn cat, cottontail, red fox and crop sprites are key quality references for character and crop detail. For trees, compare against the existing maple, oak and pine generators, but do not repeat rejected tree constructions.
3. Generate sprites with a Python script using Pillow in `tools/sprites_chatgpt/`.
4. Use only colours defined in `data/palette.lua`.
5. Every sprite/sheet must have a companion guide in `docs/sprites/`, including dimensions, frame layout, anchors, palette, generation command, intended use and limitations.
6. Commit the generator and guide. **Do not commit generated PNGs.** Claude runs the generator, checks the output and integrates approved art.
7. Do not merge pull requests. Claude reviews and integrates; Hans owns approval.
8. Append a dated entry to the bottom of `docs/AI_HANDOFF.md` for every completed art job. Never edit earlier log entries.
9. Use Canadian spelling in documentation and comments.
10. Image generation is for concept art only. Any such image must be clearly labelled **“concept only”** and must not be presented as a game-ready sprite.

## 8. Quality gate

Before handing over a sprite, ask:

- Does its silhouette read instantly at native size?
- Does it feel carved and organic rather than assembled from generic geometric primitives?
- Are its proportions and identifying features specific to the real subject?
- Are the three value steps clear, with light from the top-left?
- Is the 1-pixel warm outline controlled and consistent?
- Are texture marks sparse, directional and material-specific?
- Does it belong in the same world as the barn cat, cottontail, red fox and crop sprites?
- Does it remain crisp and legible at the game's actual display scale?
- Does the generator use only the project's palette and reproduce the asset?
- Is the companion guide complete?

A passing sprite should feel quietly alive. If it looks like a generic icon, a pile of ellipses, a noisy texture study or a flat placeholder, it is not ready.

## 9. What this style is not

- Not a literal ukiyo-e reproduction or a pastiche of any named artist.
- Not a generic anime style.
- Not watercolor, soft-focus painting or blurry gradients.
- Not a flat vector game with black outlines.
- Not endless paper grain, noise, scratches or random stippling.
- Not a reason to make the game low contrast or hard to navigate.
- Not a requirement to put Japanese motifs, architecture, clothing or symbols into this Ontario farm setting.

**The result:** an original Ontario farming world with the quiet composition, carved shapes, pigment restraint and airy atmosphere of Japanese woodblock prints, expressed through crisp, readable pixel art.

## 10. Technical limits (Claude)

Revised 2026-12-07 for the painted world. These are fixed by the hardware (R36 Max:
720x720 screen, 1 GB RAM, slow graphics chip) and by how the game draws. Ask Claude
before going outside them. The old pixel-art limits are retired; pixel sprites already in
the game keep working until painted ones replace them.

**How the game shows painted art.** The world keeps its rules grid (24x24 world pixels a
tile) and its isometric diamonds (32x16 world units). Painted art is made at **2x** that
size and the world is drawn on an 800x800 picture, smoothed down to the 720x720 screen.
One art pixel ends up about 0.9 screen pixels, so details thinner than 2 art pixels vanish.

1. **Sizes (art pixels, all at 2x).** Ground diamond 64x32. Thea and villagers 48x96.
   Small animals, crops, flowers, tufts, rocks 48x48. Trees 96x144. Shrubs and big props
   96x96. Bag and menu icons 32x32. Claude gives the exact size in each request; a sheet's
   frame size can't change once it's in the game.
2. **Format.** PNG, 8-bit RGBA, plain (not premultiplied) alpha. No JPG (no transparency),
   no WebP or other formats (LÖVE can't open them reliably on the handheld).
3. **Soft edges are fine.** Brush edges, washes and see-through pixels are welcome. In the
   clear pixels around a shape, the colour must match the shape's edge, never black or white,
   or a dark rim appears when the game smooths the picture. The checking tool fixes this.
4. **A 2-pixel clear margin inside every frame** of standing things (people, animals, trees,
   props), so smoothing never pulls in a sliver of the next frame on the sheet.
5. **Ground diamonds are painted to the full 64x32 rectangle.** The game cuts out the diamond
   itself, so carry the paint into the four corners instead of leaving them clear; otherwise
   thin seams show between tiles. Ground tiles must join any neighbour of the same kind.
6. **Anchors.** Standing things: the point touching the ground is at the bottom centre of
   the frame, 2 px above the bottom edge (inside the margin). Trees: the middle of the trunk
   base there. Tell Claude in the guide if a sprite's anchor is elsewhere.
7. **Layers (how the modular world is built).**
   - *Ground:* one diamond per tile, 2 or 3 variants per kind (grass, mowed, soil, bed, path,
     sand, shallow water). The game bends them over slopes.
   - *Edges:* soft transition overlays painted on top of a ground diamond where it meets
     another kind (grass to soil, grass to water first). One sheet per pair: 4 sides and 4
     corners, 64x32 each, see-through where the lower ground should show.
   - *Standing scenery:* trees, shrubs, tufts, flowers, rocks, logs, reeds, each its own
     sprite, sorted by depth so they overlap Thea correctly. They may spill over tile edges.
   - *Atmosphere:* at most two full-screen see-through layers at once (mist, light, tint).
   No baked full-area paintings: the screen must be built from reusable pieces.
8. **Sheets.** Frames in a grid, edge to edge (the margin is inside each frame), rows and
   columns as the request says. At most 1024x1024 per sheet and about 1.5 MB per PNG.
9. **Memory.** Every 1024x1024 sheet takes 4 MB of video memory, however plain it looks.
   All the game's art together stays under 64 MB (16 full sheets); the browser version
   needs the files themselves under about 20 MB.
10. **Animation.** Chunky and whimsical (Hans, 2026-12-07): most animations are 2 frames,
   played slowly, about 1 to 2 poses a second depending on the action (a quiet stream 1,
   a walk or a busy river about 2). 3 frames only by exception; many things are still.
   Each action (broadfork, can, shovel, ...) gets its own poses and timing, set per asset
   in data, not one speed for everything. The game never tweens between poses, but
   characters still glide smoothly across the ground while their poses step.
11. **Colours.** Painted sprites may use any colours, with their main hues taken from
   data/palette.lua so the world stays one place. Things the game draws itself (menus,
   text, light, simple boxes) stay on the palette.
12. **No ground shadows or fixed sunlight in the art.** The game draws cast shadows and
   moving sunlight. Soft shading on the object itself is fine.
13. **How art reaches the game.** Image generation or any drawing tool can make the
   source. The main painter is ComfyUI running locally on Hans's Mac (SDXL base, the Ghibli
   and Ukiyo-e LoRAs and IP-Adapter Plus for a steady character look), driven by
   tools/draw_batch.py --backend comfy from tools/local_art/sprite_matrix.csv; Draw Things
   is the fall-back and Gemini an optional by-hand route (see tools/local_art/README.md).
   Raw paintings go in art_raw/<kind>/. The finished game-size PNG is committed to assets/sprites/ with a short guide in
   docs/sprites/<name>.md (what each row and column is, the anchor). Big source images stay
   out of the repo. A small project-owned script checks size, margin, alpha and edge colour
   and makes a preview, so Hans only runs one command.
14. **Checking.** Claude places each sprite in the game, tests it on PC, and reports in
   docs/AI_HANDOFF.md. Speed on the R36 Max is checked with tools/art_stress (results
   go in the log); until then, start with small batches.

## 11. Menus and text

The interface belongs in the same cosy, hand-made world as the painted village. It
should feel like paper, ink and useful things made with care: whimsical and welcoming,
never glossy or metallic. Keep the decoration quiet so choices and words stay clear.

### Panels and pages

- Use warm paper-like surfaces, thin ink outlines and small, deliberate corner details.
  Keep the inside calm and plain enough for long lists and readable text.
- Panel borders should feel drawn or printed, not bevelled, shiny or dimensional.
  Reserve stronger decoration for the title screen and journal headings.
- The journal can feel like a well-kept field notebook: a clear page, a restrained ink
  rule, and simple tabs or page marks. Keep entries easy to scan.
- Use the project palette for all panels, text and lines the game draws itself. A painted
  paper texture or frame detail may use other colours, with its main hues drawn from the
  palette.

### Buttons and the bag

- Buttons should look like small printed labels on paper. Make the selected choice clear
  through a strong palette-colour outline or fill, not a glow or motion effect.
- Keep button wording short and its contrast high. Leave enough space around each label
  for handheld controls and touch.
- The bag grid should stay orderly and quiet. Give each 32x32 icon a clear cell, with
  simple separators and an obvious selected cell. The item picture should remain the
  focus.

### Speech bubbles

- Give speech bubbles a light paper fill, a fine ink edge and a small tail aimed at the
  speaker. Use a compact shape that does not cover faces or important parts of the scene.
- Keep bubbles high contrast and brief. On narrow screens, wrap text cleanly and allow
  enough room for the 26-pixel small text size.
- Bubbles should feel like part of the scene, not a glossy overlay.

### What menus leave out (Hans, 2026-12-15)

- No character portraits in menus or speech boxes. Keep frames, pages and bubbles about
  words, items and the world.
- Hearts are only the journal's small rows that show relationship levels (animal trust,
  villager friendship; src/journal.lua). Keep those (Hans, 2026-12-15); add no other
  heart meters.

### Type

Fonts (Hans, 2026-12-14; data/ui.lua "fonts", licences in CREDITS.md): **Cherry Swash
Bold** for headings and the title, **Itim** for everything else.

The faces should feel friendly and hand-made while staying very easy to read at
every supported size. Use a clear distinction between headings and body text. Avoid
fussy letterforms, thin strokes and tight spacing. The smallest UI text is 26 pixels;
shorten or wrap copy instead of shrinking type.

### Scale and construction

- Menus and text are laid out at the full 720x720 screen size, not at the painted world's
  2x scale.
- Text sizes are fixed in `data/ui.lua`: small 26, body 32, heading 40. Do not use
  smaller sizes.
- UI pieces drawn by the game use only colours from `data/palette.lua`. Painted UI
  pieces may use other colours, with their main hues from the palette.
- A stretchable painted frame uses nine pieces: four corners, four repeating edges and
  a centre. Keep the complete sheet at or below 1024x1024.
- Bag and menu icons are 32x32 pixels. Painted UI art is PNG, 8-bit RGBA with plain
  alpha. Avoid shaders and effects that require them.
- Check contrast and spacing on both the R36 Max's 3.5-inch square display and an iPhone.
