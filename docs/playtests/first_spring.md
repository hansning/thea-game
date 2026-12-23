# First spring · two New Games

*Both playtests here used the old calendar: 10-day seasons and 7-day weeks. The new one (#204) has longer
seasons and slower crops, so don't tune numbers from these days.*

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

## Part two · From a new farm to supper

One careful player, desktop LÖVE, testing off in a separate copy. Scripted buttons and touch walks, no direct farm actions. Eight seconds for the raccoon, five vegetables for the stand, $30 hens. Spring ends after day 10. Dates below are task completions, including the conversation that signs off earlier work.

| Day | What happened |
|---|---|
| 6 | **A friend at dusk**. Five carrots won the fox over on day 5. Owen asked the next morning. |
| 10 | **Soup for Marguerite**. After the North Woods walk on day 7, Owen’s letter came on day 8. I had sold every carrot. I’d ordered more seed and replanted. The next three carrots went straight into soup on day 9. |
| 15 | **Paloma’s field guide**. Bumblebee on day 3, firefly at dusk on day 11, monarch on day 15. Even with a hive, spring has only two kinds. Look on a clear summer day, then stay out until dusk. |
| 16 | **Quiet as a rabbit**. I stood still and offered three carrots on day 10. Paloma recognised the tame rabbit after the guide was complete. |
| 16 | **The Spring Supper**. Owen asked on day 11. I had only four vegetables that evening. Nine more on day 15 meant I could hand over six the next morning. Summer didn’t close the story. |

The stand takes the whole stack. Sell something else to keep soup carrots, or order more seeds at the mailbox. Overnight sales reached 30 after day 10. The market farmer offered the Saturday table in town on day 11. The invitation and supper can both be active.
