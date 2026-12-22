# Companion skills in the wild

Ring the companion bell in the pause menu. Choose one tame animal and walk into North Woods. You can walk past wildlife. B (X on a keyboard) engages a nearby raccoon on a clear path. Your companion attacks on its own. Move Thea out of the red ring, dodge with B or recall immediately with A (Z). The pause-menu trial is a separate introduction.

## Pick a partner

| Partner | Automatic move | R (E) at level 1 | Level 3 improvement | Level 5 passive | Five-heart bonus to R |
| --- | --- | --- | --- | --- | --- |
| Barn cat | Pounce | Sidestep redirects the warning ring towards a nearby path away from Thea | Adds 0.4 seconds to the warning | Half recovery time on a miss | Next pounce is free |
| Cottontail | Hop kick | Rally restores one footing and refreshes dodge | Also restores two stamina | Dodging a rush ends recovery early | Also guards |
| Red fox | Quick dash | Ambush doubles the next hit if it lands during rest | Also works during a warning | Resting rivals refund one stamina on hit | Bonus works in every phase |
| Rescued raccoon | Paw tap | Leaf toss interrupts a warning or rush | Adds one second to the resulting rest | Starts guarded | Also restores one footing |

The fox needs time to wind up. Watch when the rush ends and aim for the rest that follows. A marsh raccoon rushes often over short distances, so try interrupting it with Leaf toss. A bold raccoon deeper in North Woods or in Cedar Hollow rushes farther and has four stamina instead of three. Its longer rest gives the fox an opening. Geese still defend territory and cannot be caught.

## Growing together

- Two hearts earn the scarf, the bell and both starting moves. At three hearts, L (Q) guards against one rush. Dodging first preserves that guard. L and R share a 2.6 second rest. At four hearts, the quarter-second wait for a command disappears. At five, the special move gains its teamwork bonus.
- One completed encounter gives the finishing companion one point regardless of whether Thea catches the tired animal, lets it escape or chooses a nap. The same home patch cannot pay twice that day. Calling off a fight early gives no point.
- Levels 1 through 5 start at 0, 1, 2, 4 and 6 points. Levels 2 and 4 each add one maximum stamina. Check Animals in the journal for progress. Farm lessons still train farm jobs separately.
- An older save starts each partner at combat level 1 with its existing hearts. Switching companions preserves experience and stamina. Temporary commands end with the fight.

Tune moves in data/companion_skills.lua and rushes in data/encounter.lua. Run tests/companion_skills.lua and tests/encounter.lua from the game folder.
