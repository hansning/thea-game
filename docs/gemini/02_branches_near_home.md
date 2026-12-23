# Gemini job 2: winter branch chores close to home

Read CLAUDE.md first. Work only in this folder, on the branch that's already checked out.
Don't commit, push or open anything: Claude reviews the changes and does that.
Run commands inside your sandbox only. If the tests can't run there, say so and Claude will run them.

**Why:** in a playtest (docs/playtests/second_play.md, winter), the "Stack branches" chore was at (114,17),
far from the farmhouse. The walk took over two hours out of the day.

**What to build (smallest version)**
- In `chores.morning` (src/winter_chores.lua), choose the branch from those within 30 tiles of the
  farmhouse door, in a straight line. Keep the day-number rotation, so it isn't the same spot daily.
- If none are that close, offer the closest branch on the farm instead.
- Find how the code already knows where the farmhouse door is and use that. Don't type in a new pair of
  numbers if there's one to reuse. Check that it still works after the farm is moved or laid out
  differently (src/farm_move.lua), and say what you found.
- Name the 30 at the top of the file, with a short comment.

**Watch for:** two-player games need both handhelds to pick the same chore. So no random numbers, no
`pairs()` order, and nothing that depends on where a player is standing. Break ties the same way each time.

**Tests:** add to tests/winter_chores.lua: near and far branches together (near wins), only far ones
(closest wins), exactly 30 tiles away, a tie, no branches at all, and the same answer when run twice.
Also go through every windy or snowy day of one winter on the real map and print the farthest chore.
Run `bash tools/run_tests.sh winter_chores pickups sim`, then `bash tools/run_tests.sh` for all of them.
Never loosen a check to make it pass.

**Not in this job:** where branches fall (src/pickups.lua), the snow and ice chores, how many chores there
are, the wood they give, anything about idle hours or the clock (someone else is on that), or tidying.

Add one line to CHANGELOG.md. Finish by saying what you changed, what passed, what failed and what
you didn't check.
