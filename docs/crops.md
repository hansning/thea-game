# Crops: real growing data, turned into game numbers

Hans's market list (2026-12-04): bok choy, cauliflower, gai lan, tomatoes, green beans,
snow peas, peppers, onions, green onions, cilantro, corn and squash, plus the carrot we
already have. Varieties come later. The game data is in `data/crops.lua`.

## Real growing data (Prince Edward County, roughly)

Days are from planting out (transplants for tomatoes, peppers, cauliflower and onions;
direct seed for the rest) to the first harvest. These are typical figures, not exact.

| Crop | Days | Season | Frost | Water | Harvest | How it grows |
|---|---|---|---|---|---|---|
| Carrot | 70 | cool | hardy | medium | once | root; slow to sprout |
| Bok choy | 45 | cool | hardy | high | once | bolts (flowers) in heat and long days |
| Cauliflower | 70 | cool | hardy | high, steady | once | leaves tied over the head to keep it white; bolts or "buttons" if stressed |
| Gai lan | 60 | cool | hardy | medium | repeat | cut the main stem, side shoots regrow; bolts in heat |
| Tomato | 70 | warm | tender | medium | repeat for weeks | staked or caged; sprawls on the ground without |
| Green beans | 55 | warm | tender | medium | repeat | bush type; feeds the soil (nitrogen) |
| Snow peas | 60 | cool | hardy | medium | repeat | climbs: needs a trellis; stops in summer heat; feeds the soil |
| Pepper | 70 | warm | tender | medium | repeat | slow; likes heat |
| Onion | 100 | cool | hardy | low | once | long season; its smell confuses carrot pests |
| Green onions | 60 | cool | hardy | medium | cut and come again | regrows from the base |
| Cilantro | 50 | cool | hardy | medium | cut a few times | bolts fast in heat, then gives coriander seed |
| Sweet corn | 80 | warm | tender | high | once | tall; wind-pollinated, so it needs a block of plants, not a single row |
| Squash (winter) | 100 | warm | tender | medium | once | vines spread far past their hill; needs bees; keeps all winter |
| Daisy (Shasta) | 75 | cool | hardy | medium | repeat | cut flower; cutting brings more blooms |
| Black-eyed Susan | 80 | warm | hardy | low | repeat | cut flower; shrugs off dry spells |
| Aster (New England) | 100 | cool | hardy | medium | repeat | cut flower; blooms in autumn, feeds monarchs |

Wildlife: cottontails go for tender greens, beans and peas; raccoons for ripe corn,
tomatoes and squash. Old companions: corn, beans and squash together ("three sisters");
onions with carrots; cilantro and onions near tomatoes.

## Turning it into game numbers

- **Time.** One scale for every crop: 70 real days = 120 game hours of wet soil (the
  carrot), for 30-day seasons (2026-12-22; it was 24 hours when a season had 10 days).
  So `growHours = realDays x 120 / 70`: bok choy 77, beans 94, corn 137, onion and
  squash 171. Watered twice a day, a carrot takes about 7 days and an onion about 10. One number (`HOURS_PER_REAL_DAY`) tunes them all.
- **Season.** Cool crops grow fully in spring and autumn and slow in summer; warm crops
  grow fully in summer and slow in spring. Tender crops die on the first day of winter;
  hardy ones keep going through autumn.
- **Water.** Low, medium or high changes how fast its ground dries.
- **Repeat harvests.** "repeat" crops stay after picking and are ready again after
  `regrowHours`, up to `picks` times.
- **Habits** (what makes each one feel like itself):
  - *spreads*: squash vines reach into neighbouring tiles. Nothing else can be planted
    there, but weeds can't either.
  - *trellis*: peas and tomatoes need a support (a crafting recipe) or give less.
  - *tall*: corn is two tiles high, hides what's behind it and shades its neighbours.
  - *bolts*: in summer heat, a ready bok choy, gai lan, cauliflower or cilantro that
    isn't picked goes to flower (cilantro then gives coriander seed).
  - *block*: corn gives full ears only with 3 or more corn plants beside it.
  - *feedsSoil*: beans and peas leave the ground better for the next crop.
  - *needsBees*: squash yields more with pollinators nearby (the bee hotel).

## Prices: worked out from time, work and yield (Hans, 2026-12-06)

Hans asked for prices based on effort, time and yield rather than copied from a market.
`market.priceFor` in data/market.lua does it, so a new crop gets a fair price by itself:

(Since 2026-12-22 crops take five times as long, but prices haven't moved: hours are
divided by `market.formula.pace`, 5, first. The hours below are after that.)

1. **Time:** $0.15 for every game hour the plant holds its tile (growing, then regrowing
   between pickings). Squash pays for the extra tile its vines take.
2. **Work:** $0.40 for every job: planting, each watering (high-water crops need the can
   more often), each picking, and one-off care for its habits (a trellis +3 jobs; tall,
   block, bolts or needs bees +1 each).
3. **Seed:** the cost of one seed is paid back.
4. Everything is multiplied by 4 (`scale`), so a day's work feels worth it (Hans,
   2026-12-06), and the total is shared over **everything one plant gives** in a raked
   bed (3 a picking): what one picked crop is worth.
5. **Worth $5 or more:** sold one at a time, rounded to the dollar (a squash about $18).
   **Worth less:** bunched, so a few make one $5 bunch, pint or quart (Hans: nobody
   plays for 50 cents). Odd ones wait on the stand for more.

So every crop earns about the same for the tile-hours and work it costs, and none is
simply "the best". The rates are in `market.formula`, the $5 is `market.bunchPrice`.
Real market prices are lower: game money runs about 4x a real stand.

| Crop | Hours on the tile | Pieces | One plant earns | Worth each | At the stand | Real market unit (rough) |
|---|---|---|---|---|---|---|
| Carrot | 24 | 3 | $23.60 | $7.87 | $8 a bunch | $4 a bunch |
| Bok choy | 15 | 3 | $19.55 | $6.52 | $7 a head | $3 per 450 g |
| Cauliflower | 24 | 3 | $28.53 | $9.51 | $10 a head | $3 a head |
| Gai lan | 33 | 9 | $36.40 | $4.04 | $5 a bunch | about $3 a bunch |
| Tomato | 44 | 18 | $54.53 | $3.03 | $5 a quart (2 picked) | $2 to $4 a basket |
| Green beans | 31 | 15 | $36.00 | $2.40 | $5 a quart (2 picked) | $3 to $4 a basket |
| Snow peas | 33 | 15 | $42.40 | $2.83 | $5 a pint (2 picked) | $4 a pint |
| Pepper | 44 | 15 | $48.13 | $3.21 | $5 a quart (2 picked) | $2 to $3 a basket |
| Onion | 34 | 3 | $29.90 | $9.97 | $10 a basket | $3 a basket |
| Green onions | 41 | 9 | $40.40 | $4.49 | $5 a bunch | $3 a bunch |
| Cilantro | 23 | 6 | $26.00 | $4.33 | $5 a bunch | $3 a bunch |
| Sweet corn | 27 | 3 | $30.95 | $10.32 | $10 a basket | about $1 an ear |
| Squash | 34 | 3 | $55.07 | $18.36 | $18 each | $3 to $4 each |

The real prices (research/crops.lua) are only there to compare. Not counted yet: frost
risk for tender crops, and the season a crop can grow in. Both could be added later.

## What's built, and the proposed order

Built: the data above. Only the carrot can be planted; the others need the seed pouch
(in the round menu, next) and their pictures (ChatGPT). Proposed, one small PR each:

1. Seed pouch in the round menu: plant any crop, with simple stand-in pictures.
2. Seasons and frost (cool or warm, tender or hardy), and water needs.
3. Repeat harvests.
4. Habits, one at a time: squash spreading, corn tall and in blocks, trellises, bolting.
5. Pests and companions, when the raccoon deterrents come.
