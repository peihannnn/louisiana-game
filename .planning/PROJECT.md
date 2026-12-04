# Louisiana Museum Walkthrough

## What This Is

A first-person 3D walkthrough of the Louisiana Museum of Modern Art, built in Godot 4.7 and generated procedurally from code and baked data (OpenStreetMap footprints, surveyed terrain). The player explores the museum grounds and interior, talks to NPCs, takes photographs and progresses through an 8-stage story ending in a finale. It is a portfolio demo: the first impression matters most.

## Core Value

A visitor can play the walkthrough start to finish and be impressed by how it looks. If everything else fails, the full playthrough must work and the first minute must look good.

## Requirements

### Validated

- ✓ Procedural world: terrain from `data/height.bin`, buildings and rooms from `data/site.json` — existing
- ✓ First-person player with collision (`scripts/player.gd`) — existing
- ✓ NPCs with dialogue and navigation (`scripts/npc.gd`, `scripts/person.gd`) — existing
- ✓ Exhibition rooms with art and wall labels (`scripts/expo.gd`) — existing
- ✓ West wing timber interior (`scripts/westwing.gd`) and decor (`scripts/decor.gd`) — existing
- ✓ HUD: objective, map, dialogue, toast, photo UI (`scripts/ui.gd`) — existing
- ✓ Story stages 0-7 with a photo-taking mechanic and sunset/finale (`scripts/main.gd`) — existing (end-to-end behaviour unverified)

### Active

- [ ] Audit the current build end to end: confirm all 8 stages can be completed and list every bug or dead end
- [ ] Fix whatever blocks a full playthrough, up to and including the finale
- [ ] Improve lighting and sky (sunlight, shadows, sunset mood, window glow)
- [ ] Improve materials and textures (walls, wood, floors, glass, water, terrain)
- [ ] Improve art and decor (paintings, plants, furniture, cafe, props)
- [ ] Improve people and UI (character look, dialogue boxes, map, HUD)
- [ ] Reduce startup time (`_tree_fit()`, `_terrain()` in `scripts/world.gd`) and keep it running smoothly on the user's Mac

### Out of Scope

- New rooms, new story content or new gameplay systems — the goal is to finish and beautify what exists, not expand it
- Multiplayer, networking, mobile or web export — a local desktop demo is enough for the portfolio
- Large refactors for their own sake (e.g. splitting `world.gd`) — only where needed to make visual or performance work safe

## Context

- Brownfield Godot 4.7 project (Forward+, Jolt Physics, GDScript only, no addons). See `.planning/codebase/` for the full map.
- All meshes, textures and materials are generated in GDScript; there are no imported art assets.
- Known concerns (from `.planning/codebase/CONCERNS.md`): `scripts/world.gd` is ~1500 lines; `KEEP_ROOMS` is duplicated in `world.gd` and `tools/make_route_fixes.py`; stage numbers are bare integers; JSON/binary loads lack checks; NPC randomness is unseeded; no tests or CI; no save/persistence.
- Unverified: `data/collide.bin`, `data/color.bin` and `node_3d.tscn` have no visible loader or reference.
- OSM building data and Danish laser-scan terrain data may carry attribution/licence obligations that matter for a public portfolio.
- The `backup_*/` folders are old snapshots and are git-ignored.

## Constraints

- **Tech stack**: Godot 4.7, GDScript — existing project; no rewrite
- **Audience**: Portfolio demo — visual polish and a working full playthrough take priority over new features
- **Performance**: Smooth on the user's Mac with fast startup — the demo must not feel sluggish
- **Assets**: Generated procedurally — keep the no-external-assets approach unless a phase decides otherwise

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Audit the playthrough before polishing | User is unsure whether the game currently completes; polishing a broken flow wastes effort | — Pending |
| Finish and beautify existing scope, no new content | User asked to "finish it" and "make the current version prettier" | — Pending |

## Evolution

This document evolves at phase transitions and milestone boundaries.

**After each phase transition** (via `/gsd-transition`):
1. Requirements invalidated? → Move to Out of Scope with reason
2. Requirements validated? → Move to Validated with phase reference
3. New requirements emerged? → Add to Active
4. Decisions to log? → Add to Key Decisions
5. "What This Is" still accurate? → Update if drifted

**After each milestone** (via `/gsd-complete-milestone`):
1. Full review of all sections
2. Core Value check — still the right priority?
3. Audit Out of Scope — reasons still valid?
4. Update Context with current state

---
*Last updated: 2026-12-04 after initialization*
