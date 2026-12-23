# First year · 24 Fivesdays

**Careful finished with $811 and 13 tasks. Casual finished with $324 and six.** Two desktop LÖVE New Games, testing off in a separate copy, scripted buttons and touch walks. Both Engineers worked eight plots and used the honour stand. Careful rotated crops, visited town, tended twice when possible and built a scarecrow. Casual replanted carrots, watered on odd days and skipped protection. The routes differ in several ways, so the gap cannot be attributed to rotation alone.

Pairs show **careful / casual**. Cash includes the final night’s receipts. Stand dollars use C carrot, B bok choy, O onion, G green bean and T tomato. Energy and unspent points are at week’s last bedtime. Loss counts vanished plants, tasks are cumulative, and idle hours are explicit waits including shop opening and bedtime, rounded per week. Other errands were possible.

| Week | Cash $ | Stand $ | Energy | Lost | Tasks | Points | Idle h |
|---|---:|---|---:|---:|---:|---:|---:|
| 1 Mudpril | 3/3 | –/– | 110/99 | 1/2 | 4/4 | 1/1 | 68/70 |
| 2 | 32/3 | C32/– | 93/100 | 1/2 | 6/4 | 2/1 | 63/74 |
| 3 | 91/24 | B63/C24 | 101/96 | 1/1 | 7/4 | 2/1 | 69/72 |
| 4 Seedpril | 131/21 | O40/– | 102/99 | 0/2 | 8/4 | 3/1 | 66/73 |
| 5 | 152/53 | B21/C32 | 93/92 | 1/2 | 9/5 | 3/2 | 58/74 |
| 6 | 222/101 | C32/C48 | 106/100 | 1/1 | 10/5 | 4/2 | 62/72 |
| 7 Bloomgust | 295/98 | B63/– | 102/91 | 0/2 | 12/5 | 4/2 | 63/73 |
| 8 | 315/122 | G20/C24 | 102/99 | 1/2 | 12/5 | 4/2 | 66/75 |
| 9 | 381/122 | G70/– | 102/92 | 1/1 | 12/6 | 5/2 | 63/69 |
| 10 Berrygust | 416/122 | T20 G20/– | 108/99 | 1/2 | 12/6 | 5/2 | 66/75 |
| 11 | 436/122 | T20/– | 102/100 | 1/2 | 12/6 | 6/3 | 66/75 |
| 12 | 506/119 | T70/– | 104/100 | 6/1 | 12/6 | 6/3 | 67/73 |
| 13 Goldember | 506/119 | –/– | 101/91 | 1/1 | 12/6 | 7/3 | 67/74 |
| 14 | 575/223 | C72/C104 | 110/100 | 1/2 | 12/6 | 7/3 | 70/74 |
| 15 | 603/220 | C32/– | 110/100 | 0/0 | 12/6 | 7/3 | 68/73 |
| 16 Harvember | 690/220 | C24 B63/– | 101/99 | 1/2 | 12/6 | 8/3 | 70/75 |
| 17 | 718/268 | B28/C48 | 110/100 | 0/2 | 12/6 | 8/3 | 66/74 |
| 18 | 811/324 | C72 B21/C56 | 107/100 | 1/1 | 12/6 | 8/3 | 71/74 |
| 19 Frostuary | 811/324 | –/– | 108/99 | 1/1 | 12/6 | 8/3 | 74/77 |
| 20 | 811/324 | –/– | 108/100 | 0/0 | 12/6 | 8/4 | 75/78 |
| 21 | 811/324 | –/– | 110/99 | 0/0 | 12/6 | 8/4 | 76/75 |
| 22 Snowuary | 811/324 | –/– | 110/100 | 0/0 | 12/6 | 8/4 | 73/76 |
| 23 | 811/324 | –/– | 108/100 | 1/1 | 12/6 | 8/4 | 74/78 |
| 24 | 811/324 | –/– | 110/100 | 0/0 | 13/6 | 8/4 | 74/77 |

**Where the money went.** Both started with $20 and earned $10 for meeting the Wick. Careful earned $783 at the stand, $50 for supper (day 28) and $15 for the guide (32), spending $67. Casual earned $336 at the stand and spent $42. Careful reached the market invitation on day 32 but never ran a stall.

**First affordable day, careful / casual.** Each price stands alone before spending. A $30 hen took 10/23 days, or 16/31 with $46 of coop materials. The net ($50), chime ($65) and cold frame ($70) took 15/31. The scarecrow or bee hotel ($80) and big can ($85) took 16/31. The low tunnel ($100) took 18/31. Wheel hoe ($140), push seeder ($145), push mower and hive ($150 each) took 22/67. With a $30 colony the hive took 28/67, subject to the ordering season. The $500 poly tunnel took 61/never. These are cash thresholds only.

**Five numbers for Hans to try, unchanged in game**

1. Winter left 18 careful days with at least 15 idle hours. Town and woods were open, but neither route earned winter income. Try starting maple taps at winter part **5** instead of 7 in `data/plants.lua`.
2. Even days 24–25, the busiest, left about eight hours free. Try **30** seconds per game hour instead of 40 in `data/farming.lua`.
3. Careful had $3 left on day 3 and no stand payment until day 10. Try **$25** starting cash instead of $20 in `data/market.lua`.
4. Careful spotted 31 pest arrivals and cleared 30. Switching back to the can for aphids felt tedious. Try **1** new affected bed per night instead of 2 in `data/pests.lua`.
5. Rotation was manageable, with one tired planting versus 17 for Casual. For a beginner sticking with carrots, try **0.90** tired growth instead of 0.85 in `data/farming.lua`.
