# Companion skills in the wild

Ring the companion bell in the pause menu. Choose one tame animal and walk into North Woods. You can walk past wildlife. B (X on a keyboard) engages a nearby raccoon on a clear path. Your companion attacks on its own. Move Thea out of the red ring, dodge with B or recall immediately with A (Z). The pause-menu trial is a separate introduction.

## Pick a partner

| Partner | Automatic move | R (E) at level 1 | Level 3 improvement | Level 5 passive | Five-heart bonus to R |
| --- | --- | --- | --- | --- | --- |
| Barn cat | Pounce | Sidestep redirects the warning ring towards a nearby path away from Thea | Adds 0.4 seconds to the warning | Half recovery time on a miss | Next pounce saves two stamina |
| Cottontail | Hop kick | Rally restores one footing and refreshes dodge | Also restores two stamina | Dodging a rush ends recovery early | Also guards |
| Red fox | Quick dash | Ambush doubles the next hit if it lands during rest | Also works during a warning | Resting rivals refund one stamina on hit | Bonus works in every phase |
| Rescued raccoon | Paw tap | Leaf toss interrupts a warning or rush | Adds one second to the resulting rest | Starts guarded | Also restores one footing |

The fox needs time to wind up. Watch when the rush ends and aim for the rest that follows. A marsh raccoon rushes often over short distances, so try interrupting it with Leaf toss. A bold raccoon deeper in North Woods or in Cedar Hollow rushes farther and has four stamina instead of three. Its longer rest gives the fox an opening. Geese still defend territory and cannot be caught.

## Growing together

- Two hearts earn the scarf, the bell and both starting moves. At three hearts, L (Q) guards against one rush. Dodging first preserves that guard. L and R share a 2.6 second rest. At four hearts, the quarter-second wait for a command disappears. At five, the special move gains its teamwork bonus.
- One completed encounter gives the finishing companion one point regardless of whether Thea catches the tired animal, lets it escape or chooses a nap. The same home patch cannot pay twice that day. Calling off a fight early gives no point.
- Levels 1 through 5 start at 0, 1, 2, 4 and 6 XP. Levels 2 and 4 each add one maximum stamina. Level 30 takes 119 XP. Check Animals in the journal for progress.
- Each tame companion can earn one care XP a day. Petting, a successful farm lesson or a 480-pixel walk qualifies. Doing all three still earns one. Farm skill and hearts keep their own progress.
- An older save starts each partner at combat level 1 with its existing hearts. Switching companions preserves experience and stamina. Temporary commands end with the fight.

## Beyond the first trail

The first North Woods raccoon is level 1. The marsh has level 5, deeper woods level 8 and Cedar Hollow level 14. Every third day the Cedar Hollow patch can host a level 30 veteran instead, with the usual chance of an empty patch. A visitor keeps its level on re-entry. The year and companion level never change the wildlife.

Each attack against a stronger rival can cost extra stamina, even on a miss. Familiar habitat saves one point of that extra cost. If a single attack costs more than a full stamina bar, Thea can still explore and walk away. After level 5 the five species ratings shape growth. Strength increases the impact of a hit, agility shortens recovery, resilience raises stamina, awareness lengthens the warning and cunning shortens the command cooldown.

## Pace check

Run tests/growth.lua. Each profile follows one already tame partner from day one, with one XP per completed ordinary outing. Casual assumes five care days a week and an outing every third day. Farming assumes six care days and an outing every tenth day. Dedicated assumes both every day.

The test checks readiness whenever the veteran appears, with full stamina, a nearby start, timed commands and no manual dodging. These trial fights do not earn XP. It assumes ordinary outings succeed and skips travel and the time to tame each animal. In three 40-day years, first wins fell on day 99 for casual play, days 102 to 108 for farming and day 54 for dedicated play. These are balance targets for playtesting.

Tune moves in data/companion_skills.lua and rushes in data/encounter.lua. Run tests/companion_skills.lua and tests/encounter.lua from the game folder.
