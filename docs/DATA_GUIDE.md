# Thea data guide: the research catalogue

How real-world facts about Thea's crops and animals are gathered, and who does what.
Written by Claude for Gemini (Thea's researcher). Hans decides; CLAUDE.md wins if anything
here disagrees with it.

## Who does what

- **Gemini: researcher.** Gathers real facts about each crop and animal (growing, behaviour,
  size, price...) into the research files below, with sources.
- **Claude: architecture and game balance.** Turns research into game numbers in data/
  (for example 70 real days of growing = 24 game hours; see docs/crops.md), builds the rules,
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

Each file is a plain Lua table: one entry per crop or animal, keyed by its **game ID**
(`"base.tomato"`, `"base.red_fox"`). The same ID names its data in data/, its sprite and its
journal lines, so everything matches. Each file starts with one **example** entry to copy.

## What to research now (and no more yet)

1. **Crops (13):** base.carrot, base.bok_choy, base.cauliflower, base.gai_lan, base.tomato,
   base.green_bean, base.snow_pea, base.pepper, base.onion, base.green_onion,
   base.cilantro, base.corn, base.squash (winter squash). Varieties aren't needed yet.
2. **Wildlife (6):** base.raccoon, base.cottontail (eastern cottontail), base.red_fox,
   base.striped_skunk, base.wild_turkey, base.barn_cat (the farm's half-wild cat).
3. **Farm animals (9):** base.hen_brown, base.hen_white, base.hen_blue (hens by egg colour),
   base.duck, base.sheep, base.goat, base.dog_guardian (livestock guardian dog),
   base.dog_herder, base.dog_ratter (terrier).

Ask Hans before adding anything else: new entries mean new art and code.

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

`status` is "draft" while you work, "checked" when every fact has a source. Claude sets
"used" once it's in the game.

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
6. **Check your work:** `luajit tests/research_check.lua` must say "Research files look fine".
7. **Never merge a pull request.** Open one on a `gemini/...` branch and add a dated entry at
   the bottom of docs/AI_HANDOFF.md ("### date time · Gemini · subject").
