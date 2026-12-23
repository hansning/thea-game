# Gemini job 1: take vegetables back off the farm stand

Read CLAUDE.md first. Work only in this folder, on the branch that's already checked out.
Don't commit, push or open anything: Claude reviews the changes and does that.

**Why:** at the farm stand, A puts out every vegetable of that kind. A playtest sold all the
carrots that way and had none left for Marguerite's soup.

**What to build (smallest version)**
- In the stand menu (src/menus.lua, `state.menu == "stand"`), under the rows to put out, add one
  row for each thing that's on the stand now: "Take back carrots  x8". It should also show when
  her bag has nothing to sell.
- A takes back one bunch (`per` in data/market.lua), or whatever is left if there's less.
  Seedlings come back one pot at a time.
- They go back where they came from: carrots to `farm.carrots`, everything else to the bag.
  See `onPutOut` in src/menu_context.lua, and copy how it's done there.
- The rule itself is one small function in src/market.lua, beside `market.putOut`.
- Keep the same row chosen while its pile lasts, as the cellar menu does.
- She says one short, gentle line in the first person. Canadian spelling.

**Watch for:** freshness (src/freshness.lua) keeps track of when food was picked. Taking food back must not
make it lose its date, count twice or become fresher. Find out how it works first, and say what you found.

**Tests:** a new tests/stand.lua, written like tests/market.lua: a full bunch, fewer than a bunch,
a seedling, honey, carrots, an empty stand, tonight's total afterwards, and freshness.
Run `bash tools/run_tests.sh stand market seedlings sim`, then `bash tools/run_tests.sh` for all of them.
Never loosen a check to make it pass.

**Not in this job:** new buttons, prices, how the stand looks, new pictures, or tidying other code.

Add one line to CHANGELOG.md. Finish by saying what you changed, what passed, what failed and what
you didn't check.
