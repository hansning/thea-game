# Thea Art Guide

**Status:** Current approved art direction, 2026-12-07  
**Owner:** Hans  
**Art direction, asset design and companion guides:** ChatGPT  
**Game architecture, renderer integration and performance validation:** Claude Code  
**Final creative approval:** Hans

This guide defines the visual identity and art-production principles for Thea Game. It supersedes the former pixel-art direction and all conflicting pixel-specific production rules. The game remains an isometric 2.5D farming and wilderness game set in Prince Edward County, Ontario, running on LOVE 11.5 and targeting the R36 Max handheld.

This document separates art direction (owned here) from engine implementation (owned by Claude). Technical details that depend on the current renderer must be verified against the code rather than guessed.

---

## 1. The visual north star

Thea should feel like a living illustrated landscape: quiet, tactile, botanical, atmospheric and faintly enchanted. The visual language draws on the compositional clarity of ukiyo-e and the restrained pigment character of East Asian watercolor, interpreted as an original game world rather than a reproduction of a historical style.

The target is **flat, graphic painted illustration**, not pixel art, not photorealism and not a fully rendered watercolor painting.

Think:
- A maple whose crown responds to wind and species-specific growth, not a generic round lollipop.
- A distant treeline simplified into calm layers of colour and mist.
- Reeds and grasses leaning with a shared breeze.
- A fox or rabbit with a distinctive silhouette and a few purposeful marks.
- A farm that feels practical, lived-in and rooted in Prince Edward County, with small moments of wonder.

The mood is **ethereal but never vague**. Important objects, characters, terrain boundaries and interaction targets must remain readable during play.

## 2. Painted visual language

### Colour and pigment
- Use broad, calm areas of colour as the foundation.
- Keep colour relationships harmonious and restrained, with enough value and temperature contrast to separate overlapping forms.
- Allow subtle pigment variation, dry-brush character, paper warmth or occasional soft blooms where they support the image.
- Avoid glossy 3D lighting, excessive gradients, noisy texture, heavy grain and over-rendered surfaces.
- Do not force every scene into blue-and-beige or a stereotyped “Japanese” palette. Colour should suit the subject, season, material and local setting.
- The old fixed-palette and 48-colour ceiling are retired. A project palette may still be useful for consistency, but it must support the painted direction and should not be treated as a pixel-art restriction. Propose substantial palette changes for Hans's approval.

### Ink and contours
- Use elegant, controlled contours with varied weight.
- Important forms may have clear ink edges; less important edges can be thinner, broken or omitted where shapes separate through colour and value.
- Avoid uniformly thick cartoon outlines and hard black vector borders.
- Contours should describe structure, growth and movement rather than trace every detail.

### Shape and detail
- Prefer flowing organic contours, asymmetry, deliberate negative space and clear graphic silhouettes.
- Natural forms should be irregular without becoming lumpy or noisy.
- Use a small number of meaningful marks to describe bark, fur, feathers, stone, timber, leaves and other materials.
- Detail should support identity and material, not fill every empty area.
- Avoid boxy terrain, square bushes, repetitive round tree crowns, procedural-looking repetition and Minecraft-like stepped slopes.

### Atmosphere
- Create depth primarily through composition, overlap, scale, colour and detail reduction.
- Distant hills and trees should become simpler, paler and lower in contrast.
- Mist can be represented by a few calm bands or overlapping silhouettes.
- Wind should be visible in the direction of grasses, branches, leaves, clouds and loose fabric.
- Weather effects should use restrained, legible graphic forms.
- Avoid relying on expensive real-time blur, bloom, glow, particles or watercolor shaders to create the identity. The artwork should carry most of the atmosphere.

## 3. Setting and cultural identity

The setting is rural Prince Edward County and the wider Ontario landscape: farms, limestone, maples, mixed woodland, meadows, wetlands, lakeshore, local wildlife, rural roads and practical agricultural buildings.

The Asian influence is in the artistic language: composition, contour, pigment, restraint and craftsmanship. It is not a change of geographic setting.

Do not introduce Japanese scenery, architecture, clothing, symbols or ornamental motifs merely to signal the influence. Avoid literal pastiche of a named artist, print or historical work. All characters, places and assets should be original and belong to this Ontario world.

## 4. Isometric world construction

The game is an isometric 2.5D world. The existing world grid uses 24×24 world tiles projected as 32×16 screen-space diamonds. This guide does not change that projection.

The key principle is:

**The grid should organise the game, not dictate the appearance of nature.**

Do not attempt to turn continuous full-scene paintings into the main world representation. Build the world from a manageable vocabulary of reusable game assets, then use placement, overlap, variants and depth layers to make it feel organic.

### Ground and terrain
- Ground tiles, water, paths and basic terrain must obey the existing grid and projection.
- Keep tile geometry and gameplay boundaries dependable.
- Use reusable edges, corners and transition pieces for shorelines, stream banks, path edges, grass-to-dirt transitions and rock borders.
- Avoid mechanically square or hard-cut natural boundaries. Let edge pieces create irregular contours while retaining predictable tile placement.
- Keep ground texture relatively calm. Do not make every tile a unique illustration.

### Independent scenery
Trees, shrubs, tall grass, flowers, rocks, logs, reeds and similar scenery should normally be independent objects placed over the ground rather than baked into unique ground tiles.

- Scenery may extend across tile boundaries.
- Use deliberate placement offsets, scale variants and combinations to create natural groupings.
- A modest family of reusable assets is preferable to hundreds of bespoke tiles.
- Do not rotate assets where doing so would make their lighting, growth habit, anatomy or perspective implausible.
- Preserve clear walkable ground and interaction spaces.

### Depth layers and overlap
Use meaningful foreground, middle-ground and background relationships.

- Objects behind Thea should be drawn behind her.
- Foreground foliage may overlap her lower body or feet where appropriate.
- Trees and tall scenery should use sensible ground-contact positions and depth sorting.
- Distant scenery and atmospheric layers should not interfere with navigation or interaction.
- Layering should create depth without requiring elaborate 3D geometry.

### Water
Water should be assembled from reusable pieces and transitions: straights, bends, edges, junctions and endings as needed by the map system. Flow should read through restrained shape changes and limited animation, not a large animated texture or expensive shader.

## 5. Asset design by subject

### Trees and vegetation
- Base each species on its real growth habit: crown spread, branching structure, trunk proportion, leaf mass, bark and seasonal state.
- Species should be recognisable by silhouette, not merely by colour.
- Broadleaf crowns should read as coherent canopies with irregular masses and purposeful gaps, not circles glued together.
- Keep trunks and branches species-appropriate. Leafy-season branches generally sit behind foliage rather than appearing as ribs drawn across the canopy.
- Winter forms should have believable branching and enough negative space to remain legible.
- Conifers need distinct structures: shelf-like pine boughs, drooping hemlock tips, narrow cedar forms and seasonally correct tamarack.
- Meadow plants should have recognisable stems, leaf arrangements and flower heads. Grasses may lean with the wind.
- Use a restrained number of crown, scale and seasonal variants to create diversity without asset explosion.

### Animals
- Preserve believable anatomy, species-specific proportions and readable posture, with gentle stylisation.
- Give each species a distinct silhouette, centre of gravity and behaviour. A fox, rabbit, cat, duck, sheep, goat and guardian dog should not share one generic cute body shape.
- Use expressive posture and a few purposeful details rather than oversized eyes or generic mascot faces.
- Keep anatomy and proportions consistent across views and animation poses.
- Animal actions should reflect actual behaviour and physical mechanics.

### Characters and tools
- Thea must remain readable against both open ground and dense scenery.
- Maintain consistent proportions, clothing construction and identifying features between poses and actions.
- Tool use must be physically specific. Broadfork work, watering, shovelling, hoeing, harvesting, chopping and fishing each need their own recognisable choreography.
- Show correct hand placement, grip, tool angle, stance, body lean, contact point, effort and recovery.
- Do not reuse a generic reach, swing or bend animation for unrelated actions.

### Crops, flowers and small objects
- Botanical accuracy should guide leaf shape, growth habit, flower and fruit placement.
- Harvestable parts and interaction points must be obvious at gameplay scale.
- Use a small number of material-specific marks for leaf veins, bark, woven fibres, ceramic, metal or wood.
- Avoid decorative detail that competes with interaction cues.

### Buildings and props

#### Architectural identity: Asian craft × Ontario farm vernacular

Buildings should feel native to rural Prince Edward County while carrying a quiet influence from Asian domestic and agricultural craft. The blend is structural and material, not a decorative costume. A building should read first as a barn, farmhouse, shed, greenhouse, workshop or market building.

Use this vocabulary selectively:
- **Rooflines:** recognisable Ontario gable and gambrel barns, sheds, pitched farmhouse roofs, lean-tos and covered work areas. Restrained lifted eave tips, deeper overhangs, layered roof edges and refined timber fascia may add character. Keep structures plausible; no pagodas or temple halls.
- **Timber and joinery:** exposed posts and beams, braces, carefully proportioned rafters, pegged-looking joints, verandas and covered walkways.
- **Walls and materials:** board-and-batten, weathered siding, fieldstone foundations, painted timber and corrugated metal alongside timber screens, lattice, sliding doors and practical shutters.
- **Thresholds and outdoor rooms:** deep porches, covered entries, open-sided work shelters, courtyards, sheltered wash areas and verandas that support farm life.
- **Windows and openings:** familiar sash windows and barn openings, with selected lattice, slatted shutters, durable screens and broad sliding doors.
- **Age and use:** show weather, repairs and wear through a few purposeful marks rather than noisy surface texture.

By building type:
- **Barns:** Ontario agricultural identity leads. Use familiar gable or gambrel massing, large sliding doors, loft openings, practical additions and perhaps a covered side bay.
- **Farmhouses and homes:** verandas, layered eaves, timber screens and garden-facing rooms can carry stronger Asian craft influence, balanced with Ontario proportions, chimneys and stonework.
- **Sheds and workshops:** modest, utilitarian and repairable.
- **Greenhouses:** practical glass or translucent panels, frames, ventilation and attached potting/work areas.
- **Market, kitchen and community buildings:** welcoming porches, service windows, timber screens and sheltered gathering edges.

Avoid literal pagoda silhouettes, torii gates, temple ornament, stereotyped “Asian” flourishes or arbitrary East-meets-West decoration.

### Landscape and backgrounds
- Compose with overlapping foreground, middle-ground and distant layers.
- Use asymmetry, framed views, diagonal slopes, winding paths, cloud bands and open sky to guide the eye.
- Hills, shorelines, hedgerows and treelines should have flowing contours and distinct depth layers.
- Keep playable ground and interaction spaces uncluttered.

### UI and icons
- Icons should have one clear silhouette and a restrained interior mark.
- Maintain fast recognition at their actual display size.
- UI may borrow paper, ink and print-border motifs, but clarity and usability come first.

## 6. Composition and readability

- Preserve the existing isometric projection and established ground-contact/depth conventions.
- Keep the ground plane legible. Decorative contours must not disguise tile boundaries or terrain changes.
- Separate silhouettes from nearby backgrounds through value and colour contrast, not simply thicker outlines.
- Keep important interaction targets visually distinct from scenery.
- Detail density should be highest on Thea, nearby animals and interactable objects, and lower in distant scenery.
- Design and review assets at their intended in-game size and at the R36 Max's 720×720 display resolution. Fine detail that collapses into flicker or noise should be simplified.
- Preserve negative space. Dense scenery should feel composed, not cluttered.

## 7. Animation direction

Hans's direction is **chunky, deliberate animation with high action specificity. Smoothness is not the goal; readable, distinctive motion is.**

- Most animated assets should use **2 frames**; **3 frames is the usual maximum**. Static assets are entirely appropriate.
- Use strong, intentional poses and purposeful holds. Do not add in-betweens or tweening just to make movement fluid.
- Timing should be slow and understated where appropriate. As initial artistic targets, a gentle stream may change at around 1 frame per second, while a more active river may use around 2 frames per second. These are visual starting points, not universal engine constants.
- Choose timing per asset and per action. Do not impose one global playback rate.
- Water pieces should not all change in phase together; stagger neighbouring pieces where useful so a whole river does not flash simultaneously.
- Character and animal animation must remain physically specific. Each tool/action needs its own pose sequence and choreography.
- Do not invent movement for static scenery simply to make the world appear busy.
- Runtime implementation should preserve deliberate stepped timing and action-specific poses. Do not add automatic smoothing that undermines the art direction.

## 8. Hardware and performance principles

The target handheld is the R36 Max with a 720×720 display, 1 GB RAM and modest graphics hardware. The game uses LOVE 11.5.

The art direction should be ambitious in composition but economical in runtime rendering.

Prefer:
- Reusable tiles and scenery assets.
- Texture atlases where they fit the renderer's actual loading and batching approach.
- Drawing only visible map chunks and scenery.
- Pigment, contours and lighting detail baked into artwork rather than recalculated every frame.
- Modest transparent overlap and sensible sprite bounds.
- Few animated elements, with short pose sets.
- Simple optional effects rather than effects required for the art to read.

Avoid:
- Large full-screen painted backgrounds for every area as a substitute for modular world construction.
- Excessive transparent overdraw from oversized sprites.
- Expensive real-time watercolor, blur, lighting, bloom or particle systems.
- Animating every leaf, grass blade or decorative detail.

These are design priorities, not claims that performance has already been proven. Claude must benchmark a representative dense scene on the actual R36 Max, measuring frame-time consistency, memory use and loading behaviour. Do not reduce visual quality pre-emptively; measure first and simplify only where evidence requires it.

## 9. Production workflow and asset documentation

The production workflow should be simple for Hans to operate and should not require him to become a graphics programmer.

### Roles
- **Hans:** creative approval, priorities and final decisions.
- **ChatGPT:** art direction, visual specifications, concept development, asset consistency review and companion guides.
- **Gemini or other image tools:** optional concept/source-art assistance. Generated images require review and may need substantial correction; they are not automatically production-ready.
- **Copilot:** may help build and maintain the project's asset-processing utilities.
- **Claude:** renderer and game integration, technical validation, asset pipeline review and on-device performance testing.

### Asset preparation
- Do not require Krita, TexturePacker or Aseprite as dependencies.
- Prefer a small project-owned asset toolkit for repeatable tasks such as trimming, alpha checks, resizing/export, sheet and atlas assembly, previews and validation.
- Python/Pillow may be used behind the scenes for these utilities. Hans should be able to run a documented command or launcher without writing or understanding Python.
- Do not build an elaborate custom editor before a simple processing workflow has proved insufficient.
- Keep original concept/source images unchanged. Store revised versions separately and maintain a clear mapping between originals and approved revisions.
- AI-generated images may be useful source artwork, but inspect silhouette, anatomy, perspective, transparency, consistency and animation alignment. Do not assume an image is game-ready because it looks attractive at presentation size.
- Do not assume exact output dimensions, anchors, alpha format, atlas layout or frame packing. Confirm them against the current renderer before preparing production assets.

### Companion guides
Every approved sprite, sprite sheet or coherent asset family must have a companion guide in docs/sprites/. Include, as applicable:
- Asset purpose and intended use.
- Subject/species/variation and visual references.
- Source files and revision history.
- Final dimensions and frame layout, once confirmed.
- Ground/contact anchor and depth-sorting notes, once confirmed.
- Animation poses and per-action timing, if animated.
- Transparency and export details, once confirmed.
- Known limitations and integration notes.

Do not document unknown technical values as facts. Mark them pending renderer confirmation.

### Repository and handoff
- Before each art job, read this guide and the newest entries at the bottom of docs/AI_HANDOFF.md.
- Inspect relevant existing assets before creating replacements.
- Preserve original source material and follow the repository's current asset-storage policy. Do not assume generated PNGs must be excluded or included without checking the project's actual workflow.
- Claude reviews and integrates assets; ChatGPT does not merge pull requests.
- Append a dated entry to the bottom of docs/AI_HANDOFF.md for each meaningful art batch or art-direction change. Never rewrite earlier entries.
- Use Canadian spelling in documentation and comments.

## 10. Quality gate

Before an asset is approved, ask:

1. Does its silhouette and subject identity read immediately at intended in-game size?
2. Does it belong to the same painted world as the other approved assets?
3. Are its proportions, anatomy, growth habit or construction believable and specific?
4. Are colour, pigment and contours restrained and coherent?
5. Does it remain legible against the intended terrain and neighbouring scenery?
6. Does it respect the modular isometric construction and remain independently placeable where appropriate?
7. Are ground contact, overlap and depth relationships clear?
8. If animated, are the poses distinct, physically truthful and timed deliberately?
9. Has it been checked at the actual R36 Max display scale?
10. Is its companion guide complete, with unknown technical details clearly marked pending?

A passing asset should feel quietly alive and unmistakably part of Thea. If it looks like a generic icon, an over-rendered illustration, a noisy texture study or an attractive but unusable isolated image, it is not ready.

---

## 11. Technical implementation contract (Claude)

Claude owns the renderer and engine-side technical contract. This section records the known project context and the questions that must be answered from the current code. It replaces the former pixel-art-only technical restrictions.

### Known project context
- Engine: LOVE 11.5.
- Target device: R36 Max, 720×720 display, 1 GB RAM.
- World: isometric 2.5D.
- Existing world tile: 24×24 world units, projected as a 32×16 screen-space diamond.
- The art direction supports painted colour variation, controlled contour work and transparency where the renderer and asset pipeline support them. Fully opaque pixel-only artwork is no longer a requirement.

### Claude must verify and document
1. **Coordinate and scale conventions:** world units, screen projection, camera zoom, sprite scale and native asset scale.
2. **Anchors and depth:** ground-contact anchor conventions for terrain, standing objects, trees, actors and foreground overlays; depth-sort key and overlap rules.
3. **Image and alpha handling:** supported image formats, colour mode, alpha blending, edge-fringe precautions and any memory implications.
4. **Asset dimensions:** recommended source and in-game dimensions by asset category. Do not inherit the old pixel-art sizes without checking.
5. **Sheets and atlases:** supported layout, packing constraints, texture limits, loading/batching strategy and whether atlases are generated or loaded directly.
6. **Animation metadata:** per-asset and per-action frame count, frame order, duration/holds, stagger or phase offsets for repeating water pieces, and runtime behaviour for static assets.
7. **World composition:** how terrain transitions, independent scenery, foreground/middle-ground/background layers and map chunks fit the current renderer.
8. **Performance budget:** practical limits for visible sprites, texture memory, transparent overdraw and animation on the actual R36 Max, supported by a representative on-device benchmark.

Until those details are verified, treat them as **pending**, not as fixed art rules. ChatGPT owns and maintains the complete art guide and will update its art-direction and documentation sections as the project evolves. Claude should report verified implementation constraints and proposed changes through the handoff log; ChatGPT will incorporate them here.
