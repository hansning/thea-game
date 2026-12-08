# art_raw: raw paintings (ChatGPT, Gemini)

ChatGPT commits its big painted images here, on a branch, in a PR. They are not loaded by
the game. Claude runs tools/pack_painted.py on them to make the game-ready sheets in
assets/sprites/painted/. Rules for the files are in docs/AI_HANDOFF.md (Claude, 2026-12-07,
"raw paintings go in art_raw/"). Keep each file under about 3 MB.
Gemini can't commit, so Claude copies its images here (shrunk to 512 px tall).
