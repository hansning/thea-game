# Painting the farm repair pieces with Gemini

For each piece, start a new Gemini chat. Attach **two pictures**: the guide (for example `shed_broken.png`)
and `style_reference_farmhouse.png`. Then paste the prompt for that piece. Save Gemini's picture into
**Claude Projects/thea-game/thea-game/art_raw/guides_painted/** using the same name as the guide (for example
`shed_broken.png`). Claude takes it from there: clears the background, sizes it and puts it in the game.

Tip: paint the **broken** version first. Then, in the same chat, ask: *"Now paint the same object again, exactly
the same size, angle and position, but mended"* and attach the mended guide. Gemini keeps the two matching
much better that way.

---

**Every prompt starts with this paragraph:**

> Repaint the grey model in the first picture as a finished game sprite, in the painting style of the second
> picture (soft watercolour washes, fine ink outlines, muted sage, ochre and cream, weathered wood). Keep the
> model's exact shape, size, outline and viewing angle: this is a 2.5D isometric game and it must fit the grid.
> Plain white background, no ground, no grass, no shadow on the ground, no text, no border.

**Then add one line for the piece:**

- `shed_broken`: A small wooden garden shed, long neglected: grey weathered plank walls with one gap, the roof sagging at the right with missing shingles and moss, boards fallen across the door, one board lying in front.
- `shed_mended`: The same small wooden garden shed, freshly mended: straight plank walls, a neat shingle roof, a plain wooden door with an iron latch, a small window.
- `fence_span_broken`: One span of an old split-rail farm fence that has fallen down: one grey post still standing, the other leaning over, two rough rails lying on the ground.
- `fence_span_mended`: One span of a split-rail farm fence in good repair: two grey cedar posts and two rough rails between them.
- `dock_broken`: A short old wooden dock seen from above at an angle: weathered grey planks on posts, many planks rotted away or missing, especially at the far end.
- `dock_mended`: The same short wooden dock, repaired: every plank in place, weathered grey with a few newer pale planks.
