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

Wildlife: cottontails go for tender greens, beans and peas; raccoons for ripe corn,
tomatoes and squash. Old companions: corn, beans and squash together ("three sisters");
onions with carrots; cilantro and onions near tomatoes.

## Turning it into game numbers

- **Time.** One scale for every crop: 70 real days = 24 game hours of wet soil (the
  carrot, as it is now). So `growHours = realDays x 24 / 70`: bok choy 15, beans 19,
  corn 27, onion and squash 34. One number (`HOURS_PER_REAL_DAY`) tunes them all.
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

1. **Time:** $0.15 for every game hour the plant holds its tile (growing, then regrowing
   between pickings). Squash pays for the extra tile its vines take.
2. **Work:** $0.40 for every job: planting, each watering (high-water crops need the can
   more often), each picking, and one-off care for its habits (a trellis +3 jobs; tall,
   block, bolts or needs bees +1 each).
3. **Seed:** the cost of one seed is paid back.
4. That total is shared over **everything one plant gives** in a raked bed (3 a picking):
   what one picked crop is worth.
5. **Everything sells bunched at $5** (Hans, 2026-12-06: nobody wants to play for 50
   cents). A bunch, pint, quart or basket holds as many as add up to about $5, so the
   formula now decides how many go in one, not the price. Odd ones wait on the stand.

So every crop earns about the same for the tile-hours and work it costs, and none is
simply "the best". Quick, plentiful crops go many to a quart; slow, fussy ones go few to a
basket, and a squash sells on its own. The rates are in `market.formula`, and the $5 is
`market.bunchPrice`.

| Crop | Hours on the tile | Pieces | One plant earns | Worth each | Sold as ($5) | Real market unit (rough) |
|---|---|---|---|---|---|---|
| Carrot | 24 | 3 | $5.90 | $1.97 | bunch of 3 | $4 a bunch |
| Bok choy | 15 | 3 | $4.89 | $1.63 | bunch of 3 | $3 per 450 g |
| Cauliflower | 24 | 3 | $7.13 | $2.38 | basket of 2 | $3 a head |
| Gai lan | 33 | 9 | $9.10 | $1.01 | bunch of 5 | about $3 a bunch |
| Tomato | 44 | 18 | $13.63 | $0.76 | quart of 7 | $2 to $4 a basket |
| Green beans | 31 | 15 | $9.00 | $0.60 | quart of 8 | $3 to $4 a basket |
| Snow peas | 33 | 15 | $10.60 | $0.71 | pint of 7 | $4 a pint |
| Pepper | 44 | 15 | $12.03 | $0.80 | quart of 6 | $2 to $3 a basket |
| Onion | 34 | 3 | $7.47 | $2.49 | basket of 2 | $3 a basket |
| Green onions | 41 | 9 | $10.10 | $1.12 | bunch of 4 | $3 a bunch |
| Cilantro | 23 | 6 | $6.50 | $1.08 | bunch of 5 | $3 a bunch |
| Sweet corn | 27 | 3 | $7.74 | $2.58 | basket of 2 | about $1 an ear |
| Squash | 34 | 3 | $13.77 | $4.59 | 1 each | $3 to $4 each |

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
