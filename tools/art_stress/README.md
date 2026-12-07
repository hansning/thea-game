# Painterly art stress test

A separate little LÖVE program (not part of the game) that checks whether the
R36 Max can draw painterly sprites at twice the game's pixel size at 60 fps.
It paints its own placeholder pictures, so it needs no art files.

## On a PC
    love tools/art_stress

## On the handheld
1. Run `bash tools/art_stress/make-zip.sh`. It makes `build/thea-art-stress.zip`.
2. Unzip it into the `ports` folder on the SD card (next to Thea.sh). You get
   `TheaArtStress.sh` and a `theaartstress/` folder.
3. On the handheld: Ports > TheaArtStress. The first run spends a little while
   painting the test pictures. Then it runs five scenes, about 6 seconds each.
4. The results table shows on screen. Take a photo of it, or copy
   `ports/theaartstress/log.txt` off the card. Start + Select quits.

## Reading the results
- **fine** (75 fps or more): room to spare for the game's own work.
- **tight** (60 to 75): it works, with little room.
- **too slow** (under 60).
The fps numbers are with vsync off, so above-60 numbers show spare speed.
