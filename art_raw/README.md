# art_raw: raw paintings (ChatGPT, Gemini)

ChatGPT commits its big painted images here, on a branch, in a PR. They are not loaded by
the game. Claude runs tools/pack_painted.py on them to make the game-ready sheets in
assets/sprites/painted/. Rules for the files are in docs/AI_HANDOFF.md (Claude, 2026-12-07,
"raw paintings go in art_raw/"). Keep committed source images under about 3 MB.
The local-art tool saves full-size Draw Things results in art_raw/<kind>/; run
tools/pack_painted.py to crop and shrink them before committing game assets.
Gemini can't commit, so Claude copies its images here (shrunk to 512 px tall).
