# Editing maps in Tiled

Tiled is a free map editor. The farm's map is now a Tiled file, so you can
move trees, paint paths, reshape the shore and slide hills around yourself,
then see it in the game. No Terminal needed: Claude does the rest.

So far only **the farm** is in Tiled. The town and the North Woods can follow
the same way once the farm feels right.

## 1. Open the farm

1. Get the latest game on your Mac (ask Claude to "sync my local copy").
2. In Tiled: **File > Open File or Project**, then go to your game folder
   (Claude Projects > thea-game > thea-game) and open
   **data/maps/farm.tmx**.

The map shows from the same corner as the game: the house at the top, the
lake along the bottom left. Each little picture is a stand-in for one tile.
Letters on the ground show which ground it is (g yard grass, m tall grass,
h old field, d dirt path, b sand, ~ water).

## 2. The three layers

Look at the **Layers** panel (top right). Click a layer before you edit it.

| Layer | What's on it |
|---|---|
| **ground** | the ground every tile has: grass, tall grass, old field, path, sand, water |
| **things** | what stands on the ground: trees, fences, the house, barn, well, reeds... |
| **hills** | round hills (circles), each with a height |

A thing covers the ground under it. To take a tree away, rub it out on
**things** and the ground underneath shows again.

## 3. Painting tiles

1. Click the **ground** or **things** layer.
2. In the **Tilesets** panel (bottom right), click a tile.
3. Tools along the top:
   - **Stamp brush** (B): click or drag to paint.
   - **Bucket fill** (F): fills a patch of the same tiles.
   - **Eraser** (E): rubs out (use it on **things**, not on ground).
   - **Rectangle select** (R), then **Delete**: clears a box.
4. **Cmd+Z** undoes anything.

## 4. Moving and shaping hills

1. Click the **hills** layer.
2. Pick the **Select Objects** tool (S, the arrow).
3. Drag a circle to move the hill. Drag a corner handle to make it bigger or
   smaller (hold Shift to keep it round).
4. With a hill selected, the **Properties** panel shows its **height**
   (1 is a gentle rise, 3.5 is the big middle hill; 7 at most).
5. A new hill: select one, **Cmd+D** to copy it, then drag the copy where you
   want it. (Copying keeps its height setting; a circle drawn from scratch has
   none and is skipped.)

Hills flatten out near water on their own, and the ground under buildings is
levelled, so don't worry about the edges.

## 5. Save

**Cmd+S**. That's all. Then tell Claude **"pull my map edits"**. Claude
copies the file from your Mac, checks it, puts it in the game, rebuilds the
browser version and sends you a link.

## Safe to change, and what to ask Claude about

**Change freely:** ground (grass, tall grass, fields, paths, sand, water and
the shore line), trees, fences, reeds, driftwood, hills. The well, mailbox and
farm stand can move too (keep exactly one of each; the tool rack is part of the garden shed).

**Ask Claude first** (other parts of the game count on where they are):
- the house, barn, greenhouse and shed, and their doors
- the porch, ponds, pump and cold frames (their places are also written in data files)
- the gap in the top fence (the lane out) and the broken fence spots
- the dock
- the map's size: it must stay **120 x 96**, because saves remember the farm
  tile by tile

If something is off, Claude's check says what and where (for example "the
farm has one well, found 2"), so nothing breaks in the game.

**Old saves:** tiles Thea has already worked keep their soil. New ground and
moved trees show fully in a new game.

## Don't change these settings

In **Map > Map Properties**, leave **Orientation** (Isometric), **Tile Layer
Format** (CSV) and **Infinite** (off) as they are. The game reads the map in
that form.

---

### For Claude

- The game reads `data/maps/farm.tmx` at start-up (`src/tiled.lua`) and turns
  it into the same letter rows `src/map.lua` always used: on each tile, the
  last tile layer with a tile wins. Hills: the "hills" object layer, circles
  with a float property `height` (isometric object units are tile heights,
  32 per tile, both ways).
- Tile pictures and letters: `python3 tools/tiled.py tileset` makes
  `data/maps/thea_tiles.png` + `.tsx` from the LETTERS list. Only add letters
  at the end of that list (a tile's number is its place in it).
- Moving another place into Tiled: add its letters to LETTERS, run
  `python3 tools/tiled.py export <name> <TABLE in src/map.lua> [hills file]`,
  then load it in `src/map.lua` like the farm. Town buildings must keep the
  footprint of their painting (`data/building_base.lua`); add a check for that.
- "Pull my map edits": copy `data/maps/*.tmx` from Hans's local clone (device
  folder, Claude Projects/thea-game/thea-game), run `luajit tests/tiled.lua`
  and `luajit tests/sim.lua`, rebuild the browser version, open a PR.
