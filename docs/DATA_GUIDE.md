# Thea data guide: the research catalogue

How real-world facts about Thea's crops and animals are gathered, and who does what.
Written by Claude, who is also Thea's researcher (Hans dropped Gemini on 2026-12-06: its
GitHub setup was too confusing). Hans decides; CLAUDE.md wins if anything here disagrees.

## Who does what

- **Claude: researcher.** Gathers real facts about each crop and animal (growing, behaviour,
  size, price...) into the research files below, with sources found on the web.
- **Claude: architecture and game balance.** Keeps facts and game numbers apart: turns research into game numbers in data/
  (for example 70 real days of growing = 120 game hours; see docs/crops.md), builds the rules,
  and writes sprite requests.
- **ChatGPT: graphics designer.** Draws the sprites from each entry's `looks` line and
  Claude's request (docs/ART_GUIDE.md).
- **Hans:** decides what goes in the game.

Research files are **not loaded by the game**. That way a typo or a wrong number can't break
the game, and game balance stays separate from real-world facts.

## The files

| File | What's in it |
|---|---|
| research/crops.lua | vegetables and herbs |
| research/wildlife.lua | wild animals on and around the farm |
| research/farm_animals.lua | farm animals and pets |
| research/birds.lua | wild birds |
| research/fish.lua | fish of the ponds, creeks, bay and lake |
| research/insects.lua | insects and other small life (pollinators, helpers, pests, wonders) |
| research/trees.lua | trees and big shrubs |
| research/mushrooms.lua | mushrooms (with a safety rule at the top) |

The newer files (birds, fish, insects, trees, mushrooms) list their own fields in the
comment at the top of the file.

Each file is a plain Lua table: one entry per crop or animal, keyed by its **game ID**
(`"base.tomato"`, `"base.red_fox"`). The same ID names its data in data/, its sprite and its
journal lines, so everything matches. Each file starts with one **example** entry to copy.

## What to research now (and no more yet)

All 28 below were researched on 2026-12-06. Later the same day Hans asked for every
candidate in docs/catalogue_plan.md to be researched too, so the research files now hold
about 236 entries. Being researched doesn't put something in the game: Hans still picks
what goes in, wave by wave.


1. **Crops (13):** base.carrot, base.bok_choy, base.cauliflower, base.gai_lan, base.tomato,
   base.green_bean, base.snow_pea, base.pepper, base.onion, base.green_onion,
   base.cilantro, base.corn, base.squash (winter squash). Varieties aren't needed yet.
2. **Wildlife (6):** base.raccoon, base.cottontail (eastern cottontail), base.red_fox,
   base.striped_skunk, base.wild_turkey, base.barn_cat (the farm's half-wild cat).
3. **Farm animals (9):** base.hen_brown, base.hen_white, base.hen_blue (hens by egg colour),
   base.duck, base.sheep, base.goat, base.dog_guardian (livestock guardian dog),
   base.dog_herder, base.dog_ratter (terrier).

Ask Hans before putting anything else into the game (data/): new entries mean new art and code.

## Fields

Copy the example entry and fill in every field. Use `nil` only where a field doesn't apply.

- **All entries:** `status`, `name`, `looks` (one line describing colours and shape for
  ChatGPT), `sources`.
- **Crops:** `latin`, `sowing` ("direct" or "transplant"), `daysToHarvest` {min, max},
  `season` ("cool" or "warm"), `frost` ("hardy", "half-hardy" or "tender"), `water`
  ("low", "medium" or "high"), `spacingCm`, `heightCm`, `spreadCm`, `harvest` ("once" or
  "repeat"), `harvestWeeks`, `yieldPerPlant`, `priceCAD` {low, high, "unit"}, `habit`
  (how it grows: spreads, climbs, bolts...), `pests` and `friends` (game IDs).
- **Wildlife:** `latin`, `lengthCm`, `weightKg`, `active` (dawn / day / dusk / night),
  `seasons`, `diet`, `eatsCrops` (game IDs), `behaviour`, `deterredBy` (humane, organic
  methods only), `habituates` (true if it gets used to scare devices), `trustFoods`,
  `habitat`.
- **Farm animals:** `breeds`, `heightCm`, `weightKg`, `produce` {item, perWeek, notes},
  `feed`, `housing`, `temperament`, `priceCAD`, `predators` (game IDs).

`status` is "draft" while some number still lacks a source (a comment on the entry says
which), "checked" when every number has one, and "used" once it's in the game.

## Rules

1. **Real and local.** Facts for Prince Edward County, Ontario (zone 5b/6a) where it matters:
   frost dates, prices at Ontario farmers' markets, species found in southern Ontario.
2. **Cite every entry.** Prefer government, university and extension sources (OMAFRA,
   Ontario universities, Canadian Wildlife Federation, Agriculture and Agriculture-Food
   Canada). Give the title and link. If sources disagree, give the range.
3. **Metric units**, Canadian dollars, Canadian spelling.
4. **Gentle game.** Deterrents are humane and organic. No trapping, poison or harm.
5. **Facts only.** No game numbers (those are Claude's job) and no made-up abilities
   (those are ChatGPT's species notes in docs/species/).
6. **Check your work:** `lua tests/research_check.lua` (or `luajit`) must say "Research
   files look fine".
7. **Hans's local knowledge counts.** Where he corrects a price or a growing fact from
   what he sees in the County, his word wins; note "Hans, date" as the source.

## The spreadsheet ("Thea data")

Hans can see and edit every table in a Claude Sheet called "Thea data"
(https://claude.ai/artifact/VDBaWV3aMWTqBZhERo9Z8R): one tab per table, game data first,
then research. The Lua files stay the source the game builds from; the sheet is a view
Hans can edit.

- To refresh the sheet from the files: `lua tools/tables.lua`, then
  `python3 tools/tables.py xlsx`, and bring build/tables/thea_data.xlsx into a fresh Sheet
  (or rewrite the tabs). Only do this when Hans has no unsaved edits in it.
- To pull Hans's edits back: Claude reads every tab, saves them as
  build/tables/sheet.json (`{"Tab name": [[header...], [row...]]}`), runs
  `lua tools/tables.lua` and `python3 tools/tables.py diff build/tables/sheet.json`, and
  makes each listed change in the matching data/ or research/ file by hand, in a PR.
- Rows are matched by the ID column, so it must not be edited. Lists are written
  "a, b", ranges "15 to 20", and yes/no for true/false. Sources aren't in the sheet yet
  except as text; a new source typed there is fine.
