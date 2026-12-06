# Catalogue plan: what could live in Thea, and how big it should get

A **candidate list** (proposed, 2026-12-06), not a to-do list. Hans picks what goes in.
Everything here is a real species of Prince Edward County or the Lake Ontario shore, or a
crop that grows here. Hans asked (2026-12-06) for all of them to be researched now, so each has an entry in
research/*.lua with sources (following docs/DATA_GUIDE.md); a few extras turned up along
the way. Researched is not the same as chosen: only the game's data/ files decide what's in.

## Recommended final size

About **210 species and crops** in the finished game, reached in waves. That's enough for
a full year to feel alive and different each season, without so many that each one is a
thin copy of another.

| Group | Final size | First wave | Why that number |
|---|---|---|---|
| Crops (vegetables and herbs) | 30 | 13 (done) | About 8 to 12 to choose from in any one season |
| Fruit and perennials | 10 | 0 | Orchards and berries are long-term goals, so fewer is fine |
| Farm animals | 12 | 9 (done) | Each needs housing, care and art; a dozen is plenty |
| Wild mammals | 22 | 6 (done) | Each should have a clear role: pest, friend, helper or rarity |
| Reptiles and amphibians | 10 | 0 | Pond and marsh life; small art |
| Birds | 30 | 0 | The County is a famous migration stop, so birds can carry variety |
| Fish | 24 | 0 | Enough that fishing in bay, lake, marsh and creek feels different |
| Insects and other small life | 32 | 3 in the game | Cheap to draw and great for seasons |
| Trees | 24 | 20 drawn | Already near the target |
| Mushrooms | 16 | 0 | Foraging in autumn woods; teaches look-alikes |
| **Total** | **about 210 to 220** | | |

**How to avoid repetition** (this matters more than the total):

- **Season, time and place decide who shows up.** At any moment a player should meet only
  about 10 to 15 different species. Fireflies on summer nights, snow buntings in winter
  fields, walleye in the bay in spring. The same 210 feel like many more this way.
- **Every species needs one thing only it does.** If two animals play the same, cut one.
- **Rarities.** A few per group are rare or seasonal (a snowy owl, a muskellunge, a
  morel), so the journal always has something left to find.

**Handheld check.** 210 small sprites fit easily on disk. The risk is memory: today every
picture loads at start (src/sprites.lua). Past about the second wave we'll need to load a
place's pictures when Thea walks in. Not needed yet; flagged for later.

**Proposed waves** (smallest first; each is several small PRs):

1. Now: the 28 researched entries (13 crops, 6 wild animals, 9 farm animals).
2. Next: pond and garden life that ties into farming (groundhog, deer, a few birds,
   pollinators and garden pests, 6 fish for a first fishing spot). About 30 more.
3. Later: the wild places (marsh, lakeshore, woods): the rest of the birds, fish and
   mushrooms, the rarities.

## Candidates by group

Marked **(1)** if it's a good pick for the next wave.

### Crops: vegetables and herbs (13 done; about 17 more)

- Garlic **(1)** (a big County crop; planted in autumn), potato **(1)**, lettuce **(1)**,
  spinach, kale, cabbage, napa cabbage, beet, radish **(1)** (fastest crop: a beginner's
  win), cucumber, zucchini, pumpkin **(1)** (autumn fair), basil, dill.
- Asian vegetables grown in Ontario: yu choy, daikon, edamame, yard-long bean, garlic
  chives, shiso.

### Fruit and perennials (about 10)

- Strawberry **(1)**, asparagus (takes 3 years to start), rhubarb, raspberry, apple
  (the County's orchard history), pear, sour cherry, grape (County wineries), elderberry,
  haskap.
- Also worth thinking about: hops (the County grew hops in the 1800s), lavender, sunflower,
  and cover crops (clover, buckwheat, winter rye) that improve soil.

### Farm animals (9 done; about 3 more)

- Honeybee hive **(1)** (pollination ties into squash), heritage turkey, geese, rabbits,
  pig, dairy or beef cow, alpaca or donkey (both also guard flocks). The neighbour's draft
  horses already exist as a ploughing service.

### Wild mammals (6 done; about 16 more)

- Farm and garden: groundhog **(1)** (the County's biggest garden pest), white-tailed deer
  **(1)**, eastern coyote, eastern grey squirrel (black and grey), red squirrel,
  eastern chipmunk **(1)**, meadow vole, deer mouse, Virginia opossum (moving north into
  the County), big brown bat **(1)** (eats insects at dusk).
- Woods and water: porcupine, beaver, muskrat, mink, river otter, ermine (white in
  winter), fisher, star-nosed mole.
- Rare visitors: black bear, bobcat (seen only very rarely this far south).

### Reptiles and amphibians (about 10)

- Painted turtle **(1)**, snapping turtle, Blanding's turtle (at risk; a conservation
  story), eastern garter snake, milksnake, American toad **(1)**, spring peeper (spring
  chorus), green frog, northern leopard frog, red-backed salamander.

### Birds (about 30)

- Farm: barn swallow **(1)**, tree swallow, eastern bluebird **(1)** (nest boxes),
  American robin, red-winged blackbird, American crow **(1)** (corn pest), killdeer,
  bobolink and eastern meadowlark (hay-field nesters), American kestrel, red-tailed hawk.
- Garden and woods: black-capped chickadee **(1)**, blue jay, northern cardinal, American
  goldfinch, song sparrow, ruby-throated hummingbird, downy woodpecker, pileated
  woodpecker, northern flicker, cedar waxwing, Baltimore oriole, yellow warbler.
- Night: great horned owl, barred owl, northern saw-whet owl (Prince Edward Point is
  known for them in autumn).
- Water: great blue heron, Canada goose, mallard, wood duck, common loon, osprey,
  bald eagle, ring-billed gull, double-crested cormorant.
- Winter only: snow bunting, snowy owl (rare).

### Fish (about 24)

- Ponds and marsh: pumpkinseed **(1)**, bluegill, brown bullhead **(1)**, largemouth
  bass, black crappie, bowfin, longnose gar.
- Bay of Quinte: walleye **(1)** (the bay is famous for it), yellow perch **(1)**,
  northern pike **(1)**, muskellunge (rare), smallmouth bass, rock bass, freshwater drum,
  channel catfish.
- Open lake: lake trout, rainbow trout (steelhead), Chinook salmon, lake whitefish
  (the County's old fishery), cisco, Atlantic salmon (being brought back), American eel
  (at risk).
- Creeks: brook trout, white sucker, creek chub.
- Invasive (a story about balance): common carp, round goby.
- Also: crayfish (bait, raccoon food).

### Insects and other small life (3 in the game; about 29 more)

- Pollinators: honeybee, mason bee **(1)** (uses the bee hotel), leafcutter bee,
  hoverfly, eastern tiger swallowtail, black swallowtail **(1)** (caterpillars eat
  dill and carrot tops), mourning cloak, painted lady.
- Helpers: ladybug **(1)** (eats aphids), lacewing, ground beetle, common green darner
  dragonfly, damselfly, garden orb-weaver spider, earthworm **(1)**.
- Pests: aphids, cabbage white butterfly **(1)** (bok choy, cauliflower), Colorado potato
  beetle, squash vine borer, Japanese beetle, tomato hornworm, flea beetle.
- Wonders: luna moth, cecropia moth, woolly bear caterpillar (Isabella tiger moth),
  dog-day cicada, field cricket, katydid, walking stick, water strider.

### Trees (20 drawn; about 4 more)

- Already drawn (native_trees.png): sugar, red and silver maple; red, white and bur oak;
  basswood, American beech, paper and yellow birch, trembling aspen, eastern cottonwood,
  black cherry, shagbark hickory, black walnut, white ash, eastern white pine, eastern
  hemlock, eastern white cedar, tamarack.
- To add: orchard apple, wild apple, staghorn sumac (rabbit winter food), and
  serviceberry. White ash could carry a story: emerald ash borer has killed most of
  Ontario's ash trees.

### Mushrooms (about 16)

Game only: the journal should say never to eat a real wild mushroom without an expert.

- Edible, to forage: morel **(1)** (spring), chanterelle, chicken of the woods **(1)**,
  hen of the woods, oyster mushroom, giant puffball, shaggy mane, lion's mane.
- Grown on the farm: shiitake on logs, wine cap in wood-chip beds, oyster on straw.
- Look-alikes and poisonous (to learn, never eat): jack-o'-lantern (looks like
  chanterelle), fly agaric, destroying angel, false morel.
- Useful but not food: turkey tail, artist's conk, chaga (on birch).
