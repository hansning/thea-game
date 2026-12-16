# Qwen Agent Guide

This file is a lightweight working guide for local Qwen sessions. It supplements the canonical project documents; it does not replace them.

## Project at a glance

Thea is an existing, playable ecological farming and exploration action RPG built in Lua with LÖVE 11.5. The baseline target is the R36 Max handheld: RK3326, 1 GB RAM, 720×720 display, ArkOS/PortMaster, with a 60 fps goal. Keep code and assets lightweight. The game must remain playable; do not treat it as a greenfield project.

The visual direction is an illustrated, painted world with restrained watercolor variation, elegant ink contours and ukiyo-e-inspired composition, rooted in Prince Edward County, Ontario. Read `docs/ART_GUIDE.md` before touching art. Do not create art as part of a code-only task.

## Source of truth

Use this precedence:

1. Current source code, data files and tests describe what is actually implemented.
2. `CLAUDE.md` contains project-wide working rules and current implementation status.
3. `docs/design.md` distinguishes confirmed decisions from proposals and open questions.
4. `TECHNICAL_ARCHITECTURE.md` and other technical documents explain approved architecture.
5. `docs/AI_HANDOFF.md` is a historical context bridge, not a replacement for the documents above.

Read this guide first. Then inspect only the relevant sections/files needed for the assigned task. Do not dump or reread the entire handoff log by default; it is large and mostly historical. If a conflict or uncertainty affects implementation, inspect the canonical source and ask Hans rather than guessing.

## Working rules

- Make the smallest useful change. Preserve working systems and avoid unrelated refactors.
- Inspect the relevant code, data and tests before proposing edits. Check the working tree before changing anything.
- Keep new logic modular and data-driven where practical. Use stable IDs; never use list positions as persistent save IDs.
- Keep gameplay independent of physical keyboard/controller buttons. Use the existing input/action abstractions and data-driven controls.
- Preserve save compatibility. Do not change save formats or migrations unless the task explicitly requires it and Hans approves.
- Use the project's existing palette, coordinate conventions, drawing helpers and module patterns. Do not invent parallel systems.
- Keep the R36 Max in mind: modest memory, few draw calls, small images, no expensive effects or native dependencies. Pure Lua and LÖVE APIs only.
- Use Canadian spelling in user-facing text and comments.
- Do not add dependencies without approval.
- Do not claim a test, build, device check or playtest passed unless you actually ran it. State exactly what was and was not tested.
- Do not commit, push, publish, merge, or change branches unless Hans explicitly asks.

## Safe collaboration boundaries

Qwen is a focused implementation assistant, not the project's architecture owner. Claude Code remains the lead developer and integration owner; Hans owns scope and design decisions.

For isolated feature work (especially combat):

- Prefer new, self-contained modules and tests over edits to shared systems.
- Do not rewrite or broadly refactor `main.lua`, `src/map.lua`, `src/farm.lua`, `src/save.lua`, input handling, scene transitions, or shared UI/rendering code.
- Do not alter existing save data, save versions, global state conventions or shared entity schemas without explicit approval.
- Do not wire a new system deeply into the game. First provide a small, clearly documented integration seam and report the exact files/functions that would need a later hookup.
- If the requested feature cannot be implemented safely without crossing these boundaries, stop and explain the smallest required integration change instead of making it unilaterally.
- Keep experimental code separate from production code until its behaviour and interface have been reviewed.

## Combat task context

The intended combat direction is a compact, non-graphic companion action system, not a conventional turn-based battle system.

Confirmed design constraints from Hans:

- Companions may be injured or knocked out, but are never permanently lost.
- Each companion equips at most four abilities at a time. Do not add ability modifiers or a modifier system.
- There are a few weapon types with distinct feel; avoid a large generic weapon catalogue.
- Trainer-style roster battles use a maximum roster of three, rather than six.
- The broader companion vision allows a party of up to six animals, with one directly controlled at a time. Do not confuse the six-companion party concept with the three-member trainer-battle roster.
- Fleeing should combine the approaches specified in Hans's combat assignment. Do not invent a different flee system if the assignment provides the details.
- Keep danger suitable for the game's cosy tone. No graphic violence, permanent companion death or harsh fail states.

These are design constraints, not permission to implement every combat feature. The current task prompt and `docs/design.md` determine the exact scope. Treat anything not explicitly confirmed there or in Hans's prompt as proposed; ask before deciding.

## Recommended workflow for each task

1. Read this guide and identify the exact task and boundaries.
2. Inspect the relevant implementation, data definitions and tests. Report what exists before changing it.
3. Summarize the proposed smallest change and list any decisions that need Hans's approval.
4. Implement in isolated files where possible. Keep shared-file changes to the explicitly authorized minimum.
5. Add focused tests for new rules and edge cases. Reuse the project's test style.
6. Run the focused tests, then any relevant existing checks (for example, `luajit tests/sim.lua` when appropriate). Report command and result honestly.
7. Review the diff for unrelated edits, accidental save changes, debug code and unhandled edge cases.
8. Report: files created/changed, behaviour implemented, integration seam, tests run, limitations and the next smallest step.

## Response style

Be concise and concrete. Prefer a short implementation report over a long architecture essay. Distinguish facts observed in code from assumptions and proposals. If uncertain, ask one focused question rather than silently inventing a design decision.
