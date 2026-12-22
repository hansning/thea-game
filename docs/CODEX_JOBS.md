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
6. [x] **Custom main character** (done by Claude, 2026-12-21; docs/current_state.md, "The hero").
1. [ ] **Judge the newest art batch.** Follow AGENTS.md exactly. Repeat whenever there is a
   folder in `review/` on `art-review` without a verdicts.csv.
2. [x] (#135, 2026-12-21) **Mend the three old farmhouse checks in tests/sim.lua**: "three bedrooms", "an inner
   wall between two bedrooms" and "the house starts full of boxes (2)". They fail on `main`
   too. The farmhouse was made smaller on 2026-12-15 (docs/current_state.md, Roof lift-off).
   Work out for each whether the game or the check is out of date, and say why.
3. [x] (2026-12-21) **Play through the new wildlife and look for bugs**: all four wild places, the goose, the
   cat's fight, lasso, nap, carrots, the bell, saving and loading in the middle of each, and
   the journal's animal page with four animals. Fix clear bugs, each with a test.
4. [x] (2026-12-21) **Speed check for the R36** (1 GB RAM, slow chip): use tools/r36/estimate.sh and
   tools/art_stress on the farm, the town and North Woods. Fix the biggest cost only, and
   give numbers before and after.
5. [ ] **Review Claude's open pull requests** when Hans asks: bugs first, taste last.

New game features only go on this list when Hans picks them (job 6 was his).
