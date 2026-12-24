# Thea: design vision

This records decisions about the vision in docs/scope.md (Hans's complete scope, the
north star). CLAUDE.md holds the short working rules.
Each item is marked:
- **[Confirmed]**: Hans decided it.
- **[Proposed]**: an idea that hasn't been approved. Don't build it without asking.
- **[Open]**: still to be discussed.

Most of this is far off. The near-term goal is a small, finished game that's fun.

## 1. The game
- **[Confirmed]** An ecological farming and action RPG in LÖVE (Lua).
- **[Confirmed]** Story: Thea returns to her rural hometown after her parents die and
  inherits their neglected farm. A reluctant return becomes a story of restoring the
  farm, building relationships, finding wildlife and belonging.
  (This replaces the earlier "moves from the city" opening. The farm, house and
  village can stay as they are.)
- **[Confirmed]** Tone: cosy, whimsical, curious, sometimes adventurous. Welcoming,
  but not simplistic. Suitable for teens.
- **[Confirmed]** Player freedom: farming, exploring, relationships, wildlife or
  building, without having to master every system.
- **[Proposed]** Long-term ambitions: an open world, more properties and settlements,
  orchards, livestock, forestry, water management, terrain changes, a village economy,
  an agrihood, a long story with several endings, local multiplayer.

## 2. Setting and mystery
- **[Confirmed]** A slow collapse of high-energy industrial life. An AI that calls
  itself "Mother Earth" (it isn't) has limited people's access to modern technology to
  protect the planet. Its motives are preservation, not hate, but it took choices away
  from people. Keep it nuanced: not simply evil, not simply right.
- **[Confirmed 2026-12-24]** (Hans with ChatGPT) The power went out six years before the game starts; people
  call it the Rewind. E.D.E.N. (always written with the dots) did it to save people from another AI that wanted them gone. This replaces the
  "Mother Earth" motive above.
- **[Chosen by Claude 2026-12-24, Hans left it open; easy to change]** Nobody in town knows E.D.E.N.'s reason
  at the start. Before that it ran the city (trams, lights, heat) and talked with people, and it said goodbye the
  evening the power went: players gather it's an AI, nobody says so. The hero's parents died last autumn; Marguerite's letter came in winter; the hero comes home
  on the first day of spring.
- **[Confirmed 2026-12-24]** The hero came most of the way by horse and buggy (not shown yet). The bridge is
  down, so a boat brought them over the water first (Claude's addition).
- **[Hans's idea 2026-12-24; the details are Claude's]** The hero's parents ran the farm with powered aids:
  Dad had a powered right arm after an old farm accident, Mum a powered knee brace. Both stopped with the
  power. They stayed skilled farmers and carried on with fewer beds each year; what failed was the machinery the
  farm was built around, not them. The hero isn't a better farmer: they have two good arms, six years of
  practice at living without power, and Mum and Dad's notes to learn from.
- **[Confirmed]** Life relies on local resources, hand tools, animals, wind and water.
- **[Confirmed]** The early game is about Thea, the farm, her parents, the village and
  wildlife. The AI mystery unfolds slowly in the background.
- **[Proposed]** Ocular implant: a quiet field guide and journal (species, plants,
  discoveries, skills, relationships, inventory, map). It only shows what Thea has
  discovered. It never gives advice, assigns quests, reminds, directs or teleports.
  Keep the knowledge data, what's been discovered and the screen separate.
  (The bag, crafting and calendar menus could later become pages of it.)
  Built 2026-12-05: the round menu (X) with Bag, Seeds and Craft pages (src/ocular.lua).
  Changed 2026-12-06 (Hans: "the round menu seems stupid now"): a backpack (X,
  src/backpack.lua) for what Thea carries, and a journal (Start, src/journal.lua) for what
  she knows: calendar, wildlife, people, the farm, notes.
- **[Confirmed 2026-12-06]** The journal is a plain paper notebook, not the ocular
  implant (Hans). What happens to the implant idea is still open.
- **[Confirmed 2026-12-10, built]** The field guide (in the journal, Hans chose) (Hans: "an
  encyclopedia of sorts of all the veg and creatures and tools"): journal pages Garden,
  Trees and shrubs and Tools list every entry, "? ? ?" until Thea grows, owns or walks up
  to it (src/field_guide.lua; saved as "guide"). Knowledge (data/), what's found
  (field_guide) and the screen (journal) are kept separate, as above. Animals and
  insects keep their own journal pages for now.

## 3. Look and camera
- **[Confirmed 2026-12-05]** Isometric 2.5D: "a 3D feel without doing 3D".
- **[Proposed]** "Rustic digital" look: earthy colours (muted greens, warm creams,
  browns, a little amber or blue), botanical details, a field-journal feel with subtle,
  understated tech in the interface. No holograms or cyberpunk.
- **[Proposed]** A continuous world: smooth camera, zoom that depends on the area,
  no loading screens. Split the world into chunks only when it gets big.
- **[Proposed]** The sun moves east to west (left to right). Long shadows at sunrise,
  short at noon, a warm sunset, moonlight and lamps at night. Cheap 2D tricks only.
- **[Confirmed]** Free art packs can be used if their licence allows it (see CREDITS.md).

### Isometric plan [Proposed steps; full plan in TECHNICAL_ARCHITECTURE.md]
Keep the game playable after every step.
1. **Grid and drawing.** Keep the farm grid and every rule as they are. Only the
   drawing changes: each tile becomes a 32x16 diamond (scrabling's tiles), with depth
   sorting by row + column. Movement follows the D-pad on screen. Saves don't change,
   because they store plots by row and column, not by screen position.
2. **Thea and the objects.** Draw Thea, the house, well, trees and bee hotel for the
   new view (the sprite script draws new angles).
3. **Wildlife.** The raccoon in four diagonal directions; try the stag and badger.
4. **Height (later).** Raised ground, slopes and water.
Keep three kinds of position apart: grid (column, row), world (pixels on the flat
farm) and screen (where it's drawn). Only the drawing code converts world to screen.

## 4. World simulation
- **[Confirmed]** Speed toggle 0.5x to 3x changes world time (crops, weather,
  wildlife, day and night), not Thea's walking or the menus. Built.
- **[Proposed]** The world keeps going when it's off screen: crops grow, animals and
  villagers follow schedules, companions do tasks. Close things get full detail, far
  things a simple summary. One shared game clock for every system.

## 5. Farming and ecology
- **[Confirmed]** Organic farming, soil that improves with care, weather and seasons.
  Built so far: soil steps, watering, mulch, weather, seasons, bee hotel, insects.
- **[Proposed]** Later: organic matter, nutrients, compaction, soil life, crop health,
  irrigation, rotation, companion planting, pests and helpers, habitat. Plots
  remember their history. Farming is satisfying but never forced.
- **[Confirmed 2026-12-22, first version built]** One bed of cut flowers, sold in bunches at
  the farm stand. The rest of this entry is still proposed:
- **[Proposed 2026-12-10]** Flower farming and seed farming, both at
  market-garden scale (Hans): small intensive beds, not big fields. Flowers: cut-flower
  beds (the front yard was widened for the first one), picked and sold in bunches at the
  stand and the market. Seeds: not a new system but a branch off the existing "gone bad"
  stage (Hans): a crop left past its best can go to seed instead of only spoiling into
  compost (src/freshness.lua). Thea dries and cleans the seed, then keeps it for next
  year or sells packets. One simple pollination rule (Hans): each crop is
  self-pollinating (beans, peas, tomatoes, peppers) or cross-pollinating (squash, corn,
  brassicas like bok choy, gai lan and cauliflower). Cross-pollinators that go to seed
  near a relative give "mixed" seed that grows an odd plant, which teaches keeping
  them apart; bees and the bee hotel matter here. Not planned for now: trait genetics
  or breeding over many generations. Nothing built yet.

- **[Confirmed 2026-12-11, built]** Beekeeping, smallest version (Hans): Thea crafts or
  buys a hive (Hans chose crafted over mending Mum's old hives), orders a colony by mail in
  spring or early summer, the bees make honey from flowers within reach, and she takes only
  what's above the bees' winter share (no way to fail). Honey and beeswax sell at the stand
  and market; bees near crops that need them (squash) give more. **[Proposed, later]**:
  Beekeeper skill perks, smoker and veil, swarms, mites and disease, queens, more hives,
  bears or skunks raiding hives (an organic-deterrent hook), mixed seed from
  cross-pollination, bees working orchards.
- **[Confirmed 2026-12-10, built]** Trees and shrubs that feed people (Hans): nut trees
  (shagbark hickory, black walnut) drop nuts under them in autumn; pawpaws by the house
  (not native here: Thea's parents planted them) give fruit that keeps a day or two;
  native shrubs on the farm, in the North Woods and in town (serviceberry, American
  hazelnut, prickly ash, staghorn sumac, red osier dogwood) and lilacs (settler plant)
  are picked in season with A. Sugar maples (end of winter) and paper birches (early
  spring) are tapped with a crafted tap and pail; sap boils into syrup at the stove (40:1
  maple, 100:1 birch). Data: data/plants.lua; facts: research/trees.lua. Not yet: black
  walnut harming nearby crops (real, a later hook), selling nuts and syrup, planting
  trees and shrubs, painted art for most of them (stand-ins now).

## 5a. Fivesday farmers market
- **[Confirmed 2026-12-09, Phase 1 built]** Every Fivesday, 8 AM to 1 PM (not in
  winter), a market on Bramblewick's green. Thea loads a wheelbarrow at the farm stand
  (or brings an armful), sets up four crates on her table, serves a line of customers
  and refills the crates. Picked crops remember the day they were picked: just picked,
  fresh, tired, spoiled (spoiled turns into compost scraps). Market reputation (0 to
  100) grows with fresh produce and full crates and brings more customers. One real
  week of cold storage = one game day (data/crops.lua keeps). Design doc:
  https://claude.ai/artifact/TXjQ4KS18NityTovRnV6So
- **[Proposed]** Phase 2: cold cellar and compost pile. Phase 3: packing orders, named
  regulars, chatting with vendors, pushing the barrow, stall fee. Phase 4: horse wagon,
  eggs, meat, dairy, bread.
- The market is on Fivesday, so a growing year (90 days) has 18 of them.

## 5b. Calendar
- **[Confirmed 2026-12-22]** A week is five days: Onesday, Twosday, Threesday, Foursday
  and Fivesday. Fivesday is the weekend: market day, and town is at its busiest.
- **[Confirmed 2026-12-22]** A year is eight months, two to a season, starting in winter.
  Vegetables grow at a pace that suits the longer seasons. **[Proposed]** 15-day months
  (Hans said 15 to 20), and a new farm still begins on the first day of spring.
- **[Confirmed 2026-12-22, "for now"]** The months: Frostuary, Snowuary (winter), Mudpril,
  Seedpril (spring), Bloomgust, Berrygust (summer), Goldember, Harvember (autumn).
- **[Open]** Money, experience, honey and
  shelf life, which were all set for 10-day seasons.

## 6. Wildlife and companions
- **[Confirmed]** Wildlife is central: real Canadian animals with some whimsical
  abilities. Interactions: watch, shoo, deter, feed, befriend, catch, train.
- **[Confirmed 2026-12-05]** Hunting exists, for resources and pest control, as one
  interaction among many. Non-graphic. Companions in battle faint or run home, never die.
- **[Proposed]** A party of up to six companions, one controlled at a time, switchable
  in encounters. Extra animals live at the farm. Each keeps its own identity.
  Companion tasks (pollination, grazing, pest control, guarding, scouting) carry on
  off screen.
- Keep species data, each animal's own state, temperament, trust, abilities and tasks
  separate, and in data files.
- **[Confirmed 2026-12-05]** Taming comes before the round menu, with a tame barn cat at
  the start and a few more animals. Hans: combat goes with taming, and low-health animals
  are easier to tame.
- **[Proposed, built as a first step]** Tiring, not hurting: a gentle sweep lowers an
  animal's stamina; at zero it sits to rest, and food offered then counts 3x toward
  trust. Feeding alone also works. Tamed animals stay on the farm; the cat follows Thea.
  Real-time companion fights come later and can grow out of stamina.
- **[Confirmed 2026-12-05]** Catching gear by size (Hans): nets for bugs and birds, crates
  for small and medium animals, lassos for large ones. A crated animal is let go at the
  gate (it stays away a few nights) or let out on the farm to live there, still needing
  trust. Built: bug net and crate. Not yet: birds, lasso, large animals.

## 6a. Tasks (quests)
- **[Confirmed 2026-12-08]** (Hans) A first storyline of about 2 to 3 hours: Thea's first
  spring, 12 tasks ending at the Spring Supper, then free play (data/quests.lua). Tasks come
  from letters and chats and are kept in the paper journal ("To do"); no arrows or markers,
  in keeping with "never directs". Mum's diary pages stay warm and simple; the barn fire
  mystery is a much later reveal (lore). Not built: cutscenes, branching talk, new villagers.

## 6b. The outside world
- **[Confirmed 2026-12-05]** (Hans) Leaving the farm shows a zoomed-out map of the area;
  going into the village (or another place) zooms back in to a view like the farm's.
  Built first: the area map, the farm, and the village with closed buildings, before
  villagers. Later places (woods, lake shore, neighbours) plug in the same way.
- **[Built 2026-12-05]** First villagers: three with daily routines, talking, a simple
  friendship level and a shop open when its keeper is in. Names, looks and lines are
  placeholders until Hans names them.

### Mountain range [Proposed 2026-12-09, not scheduled]
Hans (2026-12-09): a mountain range with serious peaks as a wilderness area, later.
Not built yet; this is the plan to build it from.
- **Where:** Prince Edward County has no mountains, so the range sits beyond the map's
  current edge (a made-up name, e.g. "the Greyspine"), reached by one road or a ferry
  across the lake. The area map grows to show its foothills first, then the peaks in fog.
- **The look (ukiyo-e mountains):** layered ridges, each paler and bluer with distance,
  with mist bands between them (the same kasumi mist as the fog of war). Snow caps by
  height and season, dark conifers up to a treeline, bare rock and alpine meadow above.
  Seen from the farm and the area map as a painted backdrop on the horizon long before
  Thea can go there, so it pulls the player toward it.
- **Real wildlife, made-up abilities:** mountain goat, bighorn sheep, hoary marmot, pika,
  golden eagle, black bear, woodland caribou (research first, following DATA_GUIDE).
- **How it's built (technical):**
  1. The area map: heights above 6 for the range (one more character per square is
     already enough), drawn through the corners as now, coloured by height
     (forest, rock, snow), with a few painted peak sprites on the highest squares.
  2. The walkable area: a wild region like the North Woods, with hills as data, but
     taller (up to about 20 levels). Thea still climbs one level per step, so the way up
     is switchback trails and stone steps; steep faces become cliffs.
  3. Cliffs are painted cliff-face strips along steep edges, not stretched ground, so
     they read as rock walls and stay cheap.
  4. Tall rock in front of Thea fades (as trees do now), so she's never lost behind it.
  5. Two or three painted backdrop layers (distant peaks, mist) that slide slower than
     the ground as she walks. One picture each, so it costs almost nothing on the R36.
  6. The ground is already cached in a picture, so heights add little per-frame cost.
- **Smallest first version:** one valley with one peak, a switchback trail to a lookout,
  the backdrop layers, and one animal. More peaks plug in as data.

## 7. Character progression
- **[Confirmed 2026-12-09, Hans; "we'll workshop it later"]** Seven stats, 0 to 10:
  Strength, Endurance, Dexterity (handiwork: building, mending), Intelligence (knowledge,
  books, how things work), Observation (plant health, animal behaviour, tracks), Empathy
  and Charisma. Wits (2026-12-08) is gone. Building needs Dexterity and Intelligence. All farm life earns experience; each level-up gives 1 stat point. Skills unlock
  by themselves when a stat reaches 3 or 6, and some need two stats at once (e.g. Barn
  Raising = Strength 4 + Dexterity 4 + Intelligence 3). Abilities, not percentage boosts.
  Nothing is locked out for good. An average player can max all seven stats by the end of
  year 5 (Hans).
  Replaces the earlier proposal of six skill trees.
- **[Confirmed 2026-12-08]** At New Game, pick Thea's old city job (nurse, carpenter,
  teacher, cook, engineer, vet tech, artist): it sets her starting stats (5 points), plus
  3 free points. A head start, not a class.
- **[Confirmed 2026-12-09, Hans]** A new game starts with only the shovel and the watering
  can. Dad's scythe, rake and axe are in the broken garden shed (clear its door, then it's
  the tool shed). The broadfork, cover crops and companion planting come as skills later.
- **[Confirmed 2026-12-08]** The farm starts run-down: clutter to clear, and Dad's fix-it
  list (found in a box) of repairs that need skills (fence gaps, old pump, cold frames,
  porch steps; later the barn, greenhouse and Mum's beehives).
- **[Confirmed 2026-12-08, Hans]** The barn burnt down (the lore's fire). Only its strong
  fieldstone foundation stands; the barn is rebuilt on it (Heavy Lifting clears the burnt
  beams, Barn Raising rebuilds it with the neighbours, Barn Animals adds stalls).
- Full list of stats, skills and repairs: the Claude Doc "Thea: skill tree and run-down
  farm" (https://claude.ai/artifact/2EhweLn4kSc3fCpZ2UkPcx). First build:
  docs/copilot/05_stats_and_repairs.md (Copilot).
- **[Built 2026-12-22]** The first version: all seven stats, the seven jobs, eight skills,
  clutter, and repairs for the fence, dock, pump and cold frames. Still to come: running,
  the barn, greenhouse, and the skills at 6.
- **[Proposed]** Hobbies (a small hidden bonus, more found later) stay a later idea.

## 8. Saves
- **[Confirmed]** A player's farm must survive updates.
- Built: two save slots, safe writing, a save version number.
- **[Proposed]** Add a content version, migrations for old saves, a backup before each
  migration, safe defaults for new fields, and keep unknown content instead of
  deleting it. Stable IDs for everything saved (no list positions).

## 9. Multiplayer
- **[Confirmed 2026-12-05]** Long-term. A reliable single-player game comes first.
  Keep the farm state a plain grid changed through one function (farm.apply), so a
  host-based local network mode can be added later, but don't build it now.

## 9b. Other platforms
- **[Confirmed 2026-12-05]** The R36 Max is the baseline. Keep later ports possible
  (rules in CLAUDE.md, "Portability rules"); don't build any port yet.
- **[Confirmed 2026-12-05]** Phone and tablet controls: tap a spot to walk there and tap
  to interact, not a virtual D-pad. Build it when a phone version is planned. Until then,
  the browser version's on-screen buttons (web/index.html) are only for play-testing.
- **[Confirmed 2026-12-09]** On a phone held sideways: tap = walk up to it and press A,
  touch and hold = go there, faster the further and longer you press (Hans, 2026-12-22;
  running costs a little energy), buttons in the bottom corners beside the
  square game, and the game saves when the app goes to the background.

## Open questions from the scope (2026-12-05)
- **[Open]** Is "Thea" a fixed character, or the default name with character creation
  (backgrounds and hobbies)?
- **[Open]** The scope's Phase 1 (village, taming, combat, crafting, cooking, story,
  saving) is large. A smaller first slice is worth agreeing on.
- Hunting for meat and hides is in scope; keep it non-graphic (see section 6).
- Two-handheld co-op is Phase 4. The action-message design (farm.apply) stays.
- Living soil per tile and terrain height for terraforming are planned; the isometric
  plan leaves room for both (TECHNICAL_ARCHITECTURE.md, 3.4).

## 10. First release [Proposed]
One farm, a small village and area around it, basic farming, a few animals, first
taming and companions, a few villagers, a complete introductory story, reliable saving.
A small, finished game beats a pile of unfinished systems.
