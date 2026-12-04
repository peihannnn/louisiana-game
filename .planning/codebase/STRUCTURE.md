---
last_mapped_commit: 81857ce8bf88fdae2aabe14d8e43542e9a525a24
last_mapped_at: 2026-12-04
---
# Codebase Structure

**Analysis Date:** 2026-12-04

## Directory Layout

```
louisiana-game/                 # Godot project root (project.godot)
├── main.tscn                   # Main scene; attaches scripts/main.gd
├── node_3d.tscn                # Minimal scene holding one empty Node3D (not loaded by scripts read)
├── project.godot               # Engine config: name, main scene, Forward Plus, Jolt physics
├── icon.svg / icon.svg.import  # Project icon and its import metadata
├── .editorconfig               # UTF-8, root = true
├── .gitignore                  # Ignores backup_*/, .godot/, .DS_Store
├── .gitattributes
├── scripts/                    # All GDScript sources (+ .gd.uid sidecars)
├── data/                       # Surveyed site data and generated binaries
├── tools/                      # Offline Python generator (excluded from Godot via .gdignore)
├── .godot/                     # Editor/import cache (generated, git-ignored)
├── .planning/codebase/         # GSD codebase documents (this folder)
└── backup_*/                   # Historical snapshots (ignored by this analysis and by git)
```

## Directory Purposes

**`scripts/`:**
- Purpose: Every GDScript file for the game. One class per file, filename matches the concept.
- Contains: `.gd` source files, each followed by a `.gd.uid` file that Godot writes to keep resource identity stable.
- Key files: `main.gd` (orchestrator), `world.gd` (geography), `expo.gd`, `westwing.gd`, `decor.gd` (builders), `player.gd`, `npc.gd`, `person.gd` (actors), `ui.gd` (HUD).

**`data/`:**
- Purpose: Inputs read at runtime by `world.gd`, plus data consumed by the offline tool.
- Contains: `site.json` (rooms, buildings, walls, spawn, lake and Calder levels, terrain grid header), `height.bin` (float32 terrain heights, loaded by `world.gd` `build()`), `repairs.json` (wall and roof fixes applied in `_repairs()`), `route_fixes.json` (stairs, ramps and lintels, applied in `_route_fixes()`), `collide.bin` and `color.bin` (present; no loader found in the scripts read).
- Key files: `data/site.json`, `data/height.bin`, `data/route_fixes.json`.

**`tools/`:**
- Purpose: Offline build helpers that generate runtime data. Not part of the game.
- Contains: `make_route_fixes.py` (writes `data/route_fixes.json` from `data/site.json`; run with `python3 tools/make_route_fixes.py` from the project folder).
- Key files: `tools/make_route_fixes.py`. `tools/.gdignore` keeps Godot from importing it.

**`.godot/`:**
- Purpose: Engine cache (imported resources, shader cache, class and scene caches).
- Generated: Yes. Committed: No (git-ignored).

**`.planning/`:**
- Purpose: GSD project metadata and generated codebase maps. Only `.planning/codebase/` currently exists.
- Generated: Yes. Committed: Managed by the GSD workflow.

**`backup_*/`:**
- Purpose: Dated manual snapshots of earlier scene iterations (e.g. `backup_westwing3/`, `backup_terrace/`).
- Generated: Manually. Committed: No (git-ignored). Excluded from analysis.

## Key File Locations

**Entry Points:**
- `main.tscn`: main scene referenced by `project.godot`.
- `scripts/main.gd`: `_ready()` build order and frame loop.

**Configuration:**
- `project.godot`: window size 1600×900, `canvas_items` stretch, Jolt physics, navigation cell size 0.3 m, height 0.2 m.
- `.editorconfig`: general file formatting.

**Core Logic:**
- `scripts/world.gd`: terrain, buildings, rooms, navigation, collision, materials.
- `scripts/main.gd`: story stages, interaction, photography, lighting.
- `scripts/expo.gd`: exhibition art and labels.
- `scripts/westwing.gd`: West Wing interior.
- `scripts/decor.gd`: lamps, plants, benches, cafe, entrance.

**Actors and UI:**
- `scripts/player.gd`: third-person player.
- `scripts/npc.gd`, `scripts/person.gd`: NPC behaviour and procedural human model.
- `scripts/ui.gd`: dialogue, prompts, toasts, minimap.

**Testing:**
- Not detected. No `test/` directory, no GUT or other test framework configuration.

## Naming Conventions

**Files:**
- Lowercase, single-word, snake_case if multiple words: `world.gd`, `westwing.gd`, `main.gd`.
- Scenes: lowercase with `.tscn`, e.g. `main.tscn`, `node_3d.tscn`.
- Data: lowercase snake_case, e.g. `route_fixes.json`, `height.bin`.
- Python tooling: snake_case with a verb, e.g. `make_route_fixes.py`.

**Directories:**
- Lowercase single words: `scripts`, `data`, `tools`.
- Backup snapshots: `backup_<topic>` (ignored).

**Identifiers in code:**
- Constants: UPPER_SNAKE_CASE, with colour constants prefixed `C_` (`C_RED`, `C_BLACK` in `scripts/main.gd`; `C_WHITE`, `C_TIMBER` in `scripts/world.gd`) and preloaded scripts suffixed `Script` (`const WorldScript := preload(...)`).
- Functions and variables: snake_case; private helpers prefixed with `_` (`_ready`, `_build`, `_raise_ceilings`).
- Room and building ids are OpenStreetMap-style numeric strings (`"185761312"`, `"185761307-1"`), with descriptive ids for non-OSM spaces (`"villa_link"`, `"north_corridor"`, `"west_link"`).
- Signals: past tense or noun (`nav_ready`, `dialog_closed`).

## Where to Add New Code

**New exhibition art or wall labels:**
- Implementation: extend `scripts/expo.gd` (`_hang()`, `_slots()`, `_specials()`), data for entries comes from `hang_all()`.
- Textures: keep procedural generation in `expo.gd` `art_texture()`.

**New architectural area (a room set, a pavilion, a terrace):**
- Geography: `scripts/world.gd`, add a `_name()` private method and call it from `build()`.
- If the room is walkable, add its id to `KEEP_ROOMS` in `scripts/world.gd` AND `KEEP` in `tools/make_route_fixes.py`, then regenerate `data/route_fixes.json`.

**New interior furnishing or fixture (lamps, plants, benches):**
- Implementation: `scripts/decor.gd`, following `_bench()`, `_plant()` and `_pendant()` as templates.

**New NPC or visitor:**
- Behaviour and placement: `scripts/main.gd` `add_npc()` and `build_people()`; routine steps as in `scripts/npc.gd` header.
- Appearance: pass a `look` dictionary to `scripts/person.gd` `_init()`.

**New UI element (panel, prompt, overlay):**
- Implementation: `scripts/ui.gd`, build in `_ready()`, expose a public method like `toast()` or `say()`.

**New sculpture or wall text:**
- Add an entry to `props` in `scripts/main.gd` `_sculptures()` with `{id, pos, label, title, text, r}`.

**New reusable material or texture:**
- Use `world.mat()` or `world.textured_mat()` in `scripts/world.gd`; provide a unique `key` when using a custom texture.

**New static data:**
- Place JSON or binary in `data/`, load via `FileAccess` with a `res://data/...` path as `world.gd` does.

**Utilities:**
- Shared helpers: `scripts/world.gd` (static `_hash2()`, geometry helpers `_box`, `_slab`, `_quad`, `_post`).

## Special Directories

**`.godot/`:**
- Purpose: Godot editor cache.
- Generated: Yes
- Committed: No

**`backup_*/`:**
- Purpose: Manual snapshots of earlier iterations.
- Generated: Yes (by hand)
- Committed: No

**`tools/`:**
- Purpose: Offline generators for `data/`.
- Generated: No (source). Its output `data/route_fixes.json` is generated.
- Committed: Yes

---

*Structure analysis: 2026-12-04*
