# Thea

An original top-down 2D game for two kids, made with [LÖVE 11.5](https://love2d.org).
Thea moves from the city to a farm, grows food the organic way, and deals with the
wildlife that wants to eat it. Built for the R36 Max handheld (ArkOS, 720x720 screen).

Read [CLAUDE.md](CLAUDE.md) for the design rules and the current step.

## What the prototype does

- A fenced farm, 30 by 24 tiles, bigger than the screen: the camera follows Thea.
- Most of the farm is **tall fallow grass**. Mow it with the scythe first. In the middle
  is an old field of packed soil. Each tile can go:
  **tall grass** → scythe → **mowed** → broadfork → **loosened** → rake → **raked bed**.
- You can **plant into anything**, but better ground pays off (see `data/farming.lua`):

  | Ground | Grows at | Carrots per plant | Energy to prepare |
  | --- | --- | --- | --- |
  | Tall grass | 40% speed | 1 | 0 |
  | Mowed grass or packed soil | 55% / 70% | 1 | 2 or 0 |
  | Loosened soil | 90% | 2 | 3 to 5 |
  | Raked bed | full speed | 3 | 5 to 7 |

  The hint shows how many carrots you'll get, like "Plant (3 carrots)".
- Carrots only grow while their ground is **wet**. On a mild day, watering keeps it wet for
  about 8 game hours, so you water about **twice a day**. Nights are cool and dry slowly, so
  watering in the evening keeps crops growing overnight. The can holds 8 waterings; face the
  **well** with the can to refill.
- **Weather** (under the clock) changes each day: **mild**, **hot** (ground dries twice as
  fast), **cloudy** (dries slower) or **rain** (everything is watered). See `data/weather.lua`.
- **Seasons and calendar** (Start, or M on a keyboard): spring, summer, autumn and winter,
  10 days each. Summer evenings are long and winter days short. Each season has its own
  weather. In winter the ground is frozen, so crops rest until spring. The calendar shows
  the past days' weather, a two-day forecast, and which creatures are about.
- **Crafting** (X, or C on a keyboard): mowing gives fibre, the broadfork sometimes turns up a
  stone. Sugar maples and white pines drop branches (wood), lots on windy days. Make straw
  mulch (soil stays wet twice as long), a bigger watering can, or a bee hotel (more wild
  bees): carry it to any empty spot and press A, and face it and press A to move it.
- **Insects** follow their real cycles: bumblebees on warm days from spring to mid-autumn,
  monarch butterflies in summer until they fly south, fireflies on summer evenings.
- **Time speed** (R2, or V on a keyboard): 0.5x, 1x, 1.5x, 2x or 3x. At 1x a day is about 5 minutes.
- **Energy** (top left): tools use a little. When you're too tired, rest in bed.
- **Clock** (top right): the day runs 6 AM to 10 PM. The bar shows the
  daylight left; it gets dark after sunset. At 10 PM Thea goes to bed by herself. Face the
  bed and press A to sleep any time: a new day starts and energy is full.
- **The house**: walk in the front door and the view zooms through it into a roomy kitchen
  and bedroom, bigger inside than the house looks from outside (like a storybook house). The
  wood stove glows warmly, most of all at night. Walk out through the door at the bottom.
- **Cooking and eating**: face the stove and press A to cook. Roasted carrots (2 carrots) give
  30 energy; carrot soup (3 carrots and a splash of water from your can) gives 50. Meals go in
  your bag. Press X to open the bag and eat, anywhere. A raw carrot gives 6.
- **L / R** (Q / E on a keyboard) switch tools. The tool bar is along the bottom right;
  the can shows how much water is left. Hints for A and B are bottom left.
- Each tool has its own animation: a scythe swing with flying clippings, stepping on the
  broadfork and leaning back, raking back and forth, crouching to plant, pouring the can.
- A raccoon comes **only at night, at most once a night** (between about 8:30 and 9:30 PM),
  through the gap in the right-hand fence, and goes for the carrot nearest the gate. When it's
  close, red brackets appear around it: **A** shoos it, **B** sweeps it with a broom. Either
  way it goes home until the next night. If Thea goes to bed before it comes, it helps itself
  to one carrot overnight. Nobody gets hurt.
- Face a ready (orange) carrot with any tool and press **A** to pick it.

Numbers to tweak: `data/crops.lua`, `data/animals.lua`, `data/farming.lua` (soils, energy,
the day), `data/weather.lua` and `data/tools.lua`. Colours: `data/palette.lua`.

| Action | Handheld or gamepad | Keyboard |
| --- | --- | --- |
| Move | D-pad or left stick | Arrow keys or WASD |
| Use the tool, pick, shoo | A | Z or Space |
| Switch tools | L / R | Q / E |
| Sweep with the broom | B | X |
| Bag: eat and craft | X | C |
| Calendar | Start | M |
| Run outdoors | Push the left stick further, or hold Y with the D-pad | Hold Shift |
| Time speed (0.5x to 3x) | R2 | V |
| Show frame rate | Select | F1 or Tab |
| Quit | Start + Select | Esc |

## Play it in a browser

The easiest way: open the private **Thea** page on claude.ai
(<https://claude.ai/artifact/QeT3W1c3rvWpMDtBXX1YnK>), click **Click to play**, and use the
keyboard. It's the same game, built for the web with [love.js](https://github.com/Davidobot/love.js).

To make a new browser version after changing the game: run `bash tools/make-web.sh`
(needs Node.js), then ask Claude to republish `build/web/` to that same page.

## Play it on a Mac

You don't need an emulator. LÖVE runs the same game on a Mac in a 720x720 window,
the same size and shape as the R36 Max screen.

1. Go to <https://love2d.org>, download **LÖVE 11.5 for macOS**, unzip it, and drag
   **love.app** into your Applications folder.
2. The first time you open it, macOS may say it can't check love.app for malware. LÖVE is
   safe and open source, but its Mac app isn't registered with Apple. To allow it once:
   - Optional check that your download is genuine: in Terminal, run
     `shasum -a 256 ~/Downloads/love-11.5-macos.zip`. It should print
     `6795bb3a1656af6a2fdfe741e150787b481886d3a280327a261a3fdded586913`.
   - Try to open love.app, then go to **System Settings > Privacy & Security**, scroll down,
     click **Open Anyway** next to the message about love, and confirm.
3. Get the game: on GitHub, green **Code** button, **Download ZIP**, then unzip it.
   (Or, if you use git: `git clone https://github.com/hansning/thea-game.git`.)
4. Drag the game folder (the one with `main.lua` inside) onto **love.app**. Thea opens.
   - Same thing from Terminal: `open -n -a love ~/Downloads/thea-game-main`
5. Play with the keyboard, or plug in a USB or Bluetooth gamepad (Xbox, PlayStation,
   8BitDo and similar). Its D-pad, left stick, A and Select work like the handheld's.

On a Mac the frame rate may show far above 60. That's normal; the handheld is what counts.

## Play it on the R36 Max (ArkOS + PortMaster)

You need PortMaster on the handheld (ArkOS includes it under **Options > Tools**).

1. On the handheld, open **PortMaster** with wifi or ethernet connected, and install
   the **love_11.5** runtime (look for Runtimes in PortMaster's options menu). An easy
   shortcut: install any free LÖVE game from PortMaster, such as **2048 Plus**, and
   PortMaster fetches the runtime for you. Thea will tell you if it's still missing.
2. On your Mac, in Terminal, go to this repo folder and run `bash tools/make-port.sh`.
   It makes a `build/ports/` folder.
3. Turn off the handheld and put its SD card in your Mac. Open the **EASYROMS**
   drive and find the `ports` folder.
   (If your R36 Max uses two SD cards, use the `ports` folder on the second card.)
4. Copy everything inside `build/ports/` into that `ports` folder. You should end up with
   `ports/Thea.sh` and `ports/thea/gamedata/main.lua`.
5. Eject the card safely, put it back, and turn on the handheld.
6. Go to **Ports**. If Thea isn't listed, press Start, choose **Quit**, then
   **Restart EmulationStation**.
7. Start **Thea**.

What to check on the handheld:
- The farm fills the whole square screen, with no black bars.
- D-pad and left stick both move Thea. A plants, harvests and shoos.
- Press Select: the frame rate in the top right should stay near 60.
- Start + Select quits back to the menu.
- If it doesn't start, look at `ports/thea/log.txt` on the SD card and send it to Claude.
- If A and B seem swapped, note it down; we'll fix the button mapping in the next step.

## Checking the rules without a window

`luajit tests/sim.lua` (or `lua5.1 tests/sim.lua`) plays through planting, a raccoon raid,
shooing and harvesting, and prints PASS or FAIL for each.

## Folder layout

- `main.lua`, `conf.lua`: start here
- `src/`: game code
- `data/`: crops, animals and the colour palette, as tweakable numbers
- `assets/sprites/`: pixel-art sprite sheets, made by `tools/make_sprites.py`
  (see `docs/sprites-contact-sheet.png` for all of them at 4x)
- `docs/`: vision and roadmap
- `portmaster/`: the launcher for the handheld
- `tools/`: helper scripts
