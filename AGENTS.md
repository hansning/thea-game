# Judging Thea's art (for Codex)

Your job in this repository is to look at painted sprites and say which are good enough
for the game. Don't paint or edit pictures, and don't change game code or any other file.

## What to do
1. Work on the `art-review` branch. Find the batch in `review/<batch-id>/`. If Hans doesn't
   name one, take the newest folder that has no `verdicts.csv`.
2. Look at `docs/style_reference_from_hans.png`. That is the target look. Ignore its
   buttons, hearts and small map; only the painting style matters.
3. Open every `sheet_NN.jpg` in the batch and actually look at each numbered picture.
   `index.csv` lists the ids and names. If you can't view the images, stop and say so.
   Never guess from the names.
4. Write `review/<batch-id>/verdicts.csv`, one line for every id in `index.csv`:

   ```
   id,name,verdict,reason
   01,red_fox_stand,keep,
   02,barn_red,redo,flat front view
   ```

   - `id` and `name` exactly as in `index.csv`.
   - `verdict` is `keep` or `redo`, nothing else.
   - `reason` is a few words, no commas. It can be blank for `keep`.
5. Open a pull request into `art-review` (not `main`) with only that file, and tell Hans
   how many are keep and redo.

## Keep it only if all of these are true
- **Style:** painted storybook watercolour with fine ink lines, like the reference. Not a
  photo, 3D render, sticker, flat cartoon or glossy clip art.
- **Body:** animals and people have natural proportions. Redo anything fat, round, chubby
  or big-headed, and any extra, missing or joined legs, ears or tails.
- **Angle:** buildings and objects are seen from above at a real isometric angle, with two
  sides and the top showing. Redo flat front or side views. Animals and trees may be side on.
- **Cut-out:** one whole subject on a plain background, with clean edges and nothing cut
  off. Redo if there is scenery, ground, a frame, or a background that blends into it.
- **Subject:** it is clearly the thing its name says, with no writing or stamps.

When unsure, choose `redo`. A repaint is free; a bad sprite in the game is not.

## Anything other than judging art
Read `CLAUDE.md` first: it holds the project's rules. If Hans says "do the next job", the list is
in `docs/CODEX_JOBS.md`. (The "only that file" limits above are for art judging.)
