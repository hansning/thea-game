# Farm and farmhouse timing

The same optimisations landed in #206 while this review was open. These are the measurements from before that merge. The 60 fps estimate is a ceiling. It cannot establish how the handheld runs.

Three alternating pairs on desktop Mac LÖVE, using the R36 estimator and calibration with 94 ripe beds, 120 warm-up frames and 300 timed frames. Main was 78f6676. Native LÖVE replaced the virtual display launcher.

| Scene | Main ms | With changes ms | Draw calls | Estimated fps before and after |
|---|---|---|---|---|
| Farm | .367, .356, .337 | .359, .342, .343 | 153 | 60 |
| House | .409, .407, .412 | .420, .388, .410 | about 171 | 60 |

Both changes in median were within run-to-run variation. In a separate instrumented run the three largest sections were update (136 and 140 microseconds), standing objects (107 and 138) and ground including view setup (56 and 63). Each pair gives farm then house.

Seed 1729, fixed 1/60 second steps, frame 150. The before and after PNGs in [farm-speed](../screenshots/farm-speed/) matched byte for byte in both scenes.
