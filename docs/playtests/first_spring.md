# First spring · two New Games

Desktop LÖVE, testing off in a disposable copy. Scripted buttons and touch walks, no direct farm actions. Both Engineers spent two points on Intelligence and Observation and kept one. Careful watered dry crops and built a scarecrow. Late stayed home until 10 am, watered on days 1 and 5 and skipped protection. Wake time is fixed. Both closed and continued on days 1, 5 and 10. Continue kept progress but restarted the day at dawn with full energy, so day 1 understates the work.

Each pair is **careful / late**. Cash and rounded energy are at bedtime, before overnight receipts. Sales are bunches credited that night. Losses count vanished plants from the last round to dawn. Idle hours are the final wait for bedtime, an upper bound since other errands were possible.

| Day | $ | Energy | Picked | Sold | Lost | Points left | Idle h |
|---|---|---|---|---|---|---|---|
|1|13/13|96/100|0/0|0/0|1/1|1/1|4.2/4.9|
|2|13/13|93/96|9/0|9/0|1/1|1/1|4.5/4.9|
|3|23/1|89/100|0/0|0/0|0/1|1/1|4.9/4.9|
|4|23/1|100/100|14/0|13/0|0/1|1/1|1.8/4.9|
|5|124/1|100/98|4/4|2/3|0/1|1/1|4.5/4.7|
|6|134/25|98/100|2/1|1/1|1/1|1/1|1.3/4.7|
|7|139/6|100/100|1/0|0/0|0/1|1/1|4.6/4.9|
|8–10 each|139/6|100/100|0/0|0/0|0/0|1/1|4.9/4.9|

**First completions.** Both finished Home again, the shed and A first bed on day 1 and Meet the Wick on day 2. Barn cat took 5/8 days. Careful finished Honour box on day 3, Mum’s walk on 4 and Masked visitor by 5. Late picked five of the six required vegetables. Neither finished Paloma’s field guide, Quiet as a rabbit, A friend at dusk, Soup for Marguerite or Spring Supper. The net needs three different catches. Selling all carrots left none for soup. The quest tests pass through supper, but these runs do not establish completion dates for those five. Neither reached the separate 30-sale market invitation.

**First seen.** Running and both skills on day 1, red mailbox on 2, weeds pulled on 3, coop on 3 and first hen and seed ribbon on 4. A separate run planted onions beside carrots on day 2 and confirmed both got help on 3. Fixed two blockers during testing. Home again required three boxes but only two existed. Crafting the bug net tried to count a missing item stack.

**Three numbers to try, pending Hans’s decision**

- Late lost seven plants. Try 8 seconds to shoo the raider, up from 5 in `data/animals.lua` (`eatTime`).
- Late earned enough but missed the stand task by one vegetable. Try 5 picked instead of 6 in `data/quests.lua` (`q_stand`).
- Late built a coop but could not afford a hen. Try $20 instead of $30 in `data/breeds.lua` (`price`).
