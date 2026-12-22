# Big jobs for ChatGPT (Codex)

Hans wants the usage-heavy work done by ChatGPT, so Claude can stay light (2026-12-21).
When Hans says "do the next job", take the first job below that isn't marked done. Read
CLAUDE.md first, then only the parts of docs/current_state.md the job needs.

## Rules for every job
- One job, one branch (`codex/<short-name>`), one pull request into `main` (art verdicts go
  into `art-review`, see AGENTS.md). Never merge: Hans decides.
- Keep it to the job. Note other ideas in the pull request instead of building them.
- Run every file in tests/ with LuaJIT or Lua 5.1 and say in the pull request what passed,
  what failed and what you did not check. Never loosen a check just to make it pass.
- If you can run the game, attach 720x720 screenshots of what changed.
- Tick the job off here in the same pull request, and add one line to CHANGELOG.md.

## Jobs, in order
**Do job 6 first (Hans, 2026-12-21), then carry on from job 1.**

6. [ ] **Custom main character, smallest version.** At New Game the player changes how
   Thea or Leo looks, using the pictures we already have. Don't paint anything new.
   - **Choices:** body (Thea or Leo), skin tone, hair colour, shirt colour
     and name. About 5 or 6 tones for skin and for hair. The first
     choices are Thea and Leo exactly as now, so nobody has to customise.
   - **Names:** Thea and Leo are only the defaults, already filled in (Hans, 2026-12-21). The
     player can keep them or type their own by D-pad, no keyboard. Reuse the companion naming
     screen from #145 if it is on `main` by then. An empty name goes back to the default. Keep
     names short enough for every place they show. Pronouns still come from data/heroes.lua.
     Leo's ID and sheet names are still "theo". Don't rename them: saves use the ID.
   - **Build on what's there:** data/heroes.lua (the two heroes and their words),
     src/title.lua (the "hero" page), src/wardrobe.lua (recolours the shirt once, when it
     is put on) and data/outfits.lua. Choices go in a data file. Every sheet the hero uses
     (walk, work, water) must match.
   - **The hard part:** hair, skin, apron and boots are close in colour, so picking pixels by
     hue alone may spill over. Try that first; if it spills, make small mask files with a
     script. Tools and water must keep their colours. Show every tone on both bodies, from
     the front and the back, in one screenshot sheet in the pull request.
   - **Clothes:** the shirt colour is the starting outfit. Buying clothes at the general store
     must still work, and must not reset hair or skin.
   - **Words:** every story line must use the chosen name and the hero's pronouns through heroText in
     main.lua. Search for "Thea" typed straight into lines the player sees.
   - **Saves:** store choices by ID with safe defaults. Old saves load as the same Thea or
     Leo, with the default name. Bump save.VERSION and add a migration if the shape changes. Test both.
   - **Testing mode** starts straight on the farm, so also add a "Change hero" row to the
     pause menu there, or Hans can't reach it.
   - **Not in this job:** new hairstyles, body shapes, hats, glasses or new paintings.
1. [ ] **Judge the newest art batch.** Follow AGENTS.md exactly. Repeat whenever there is a
   folder in `review/` on `art-review` without a verdicts.csv.
2. [x] (#135, 2026-12-21) **Mend the three old farmhouse checks in tests/sim.lua**: "three bedrooms", "an inner
   wall between two bedrooms" and "the house starts full of boxes (2)". They fail on `main`
   too. The farmhouse was made smaller on 2026-12-15 (docs/current_state.md, Roof lift-off).
   Work out for each whether the game or the check is out of date, and say why.
3. [ ] **Play through the new wildlife and look for bugs**: all four wild places, the goose, the
   cat's fight, lasso, nap, carrots, the bell, saving and loading in the middle of each, and
   the journal's animal page with four animals. Fix clear bugs, each with a test.
4. [ ] **Speed check for the R36** (1 GB RAM, slow chip): use tools/r36/estimate.sh and
   tools/art_stress on the farm, the town and North Woods. Fix the biggest cost only, and
   give numbers before and after.
5. [ ] **Review Claude's open pull requests** when Hans asks: bugs first, taste last.

New game features only go on this list when Hans picks them (job 6 is his).
