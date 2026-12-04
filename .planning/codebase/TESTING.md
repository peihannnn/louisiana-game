---
last_mapped_commit: 81857ce8bf88fdae2aabe14d8e43542e9a525a24
last_mapped_at: 2026-12-04
---
# Testing Patterns

**Analysis Date:** 2026-12-04

## Test Framework

**Runner:**
- No automated test framework is installed or configured. No GUT, GdUnit4, or other GDScript test addon is present in the project (`project.godot` has no test plugin enabled, and no `addons/` directory exists).
- Config: Not detected. No test config file exists.

**Assertion Library:**
- Not applicable. No assertion library in use. The only assertion-like checks in the code are runtime guards in scripts (see Error Handling in `.planning/codebase/CONVENTIONS.md`), such as the `push_warning` data check in `scripts/world.gd`.

**Run Commands:**
```bash
# No test command is defined. Verify changes by running the scene in the Godot 4.7 editor:
# open the project folder, then press F5 (Run Project). Main scene: res://main.tscn

python3 tools/make_route_fixes.py   # Regenerates data/route_fixes.json from data/site.json (run from project root)
```

## Test File Organization

**Location:**
- No test files exist. There are no `test/`, `tests/`, `*_test.gd`, or `test_*.gd` files in the repository (excluding `backup_*/`, which are snapshots and not tests).

**Naming:**
- Not applicable. If tests are added, a common Godot convention is `test/` at the project root with `test_<script>.gd` names. This is a suggestion, not an existing pattern.

**Structure:**
```
louisiana-game/
├── scripts/        # Game code under test (no tests present)
├── tools/          # Python data generator (no tests present)
└── data/           # JSON/BIN inputs
```

## Test Structure

**Suite Organization:**
- Not applicable. No suites exist.

**Patterns:**
- None in use.

## Mocking

**Framework:** Not applicable.

**Patterns:**
- No mocks exist. Scripts receive their collaborators as untyped references passed in at construction or setup. For example, `scripts/npc.gd` `setup(_id, _name, look, _routine, _world)` takes the world reference, and `scripts/decor.gd` and `scripts/expo.gd` take the world through `_init(w)`. If you add tests, passing a stub object with the same methods (e.g. `nav_path`, `is_nav_ready`, `room_by_id`, `mat`, `_box`) is the natural seam.

**What to Mock:**
- The world reference (`world.gd`) when testing `scripts/npc.gd` routine logic, so the navigation map is not required.
- Input (`Input.is_physical_key_pressed`) when testing `scripts/player.gd` movement.

**What NOT to Mock:**
- Pure geometry helpers and data parsing should run on real data. `tools/make_route_fixes.py` already reads the real `data/site.json`.

## Fixtures and Factories

**Test Data:**
- Existing data is the closest thing to fixtures: `data/site.json` (building footprints, walls, villa), `data/route_fixes.json` (generated ramps, stairs, walls), `data/repairs.json`, `data/height.bin`, `data/color.bin`, `data/collide.bin`.
- Routine data in `scripts/npc.gd` uses the step shapes documented in its header (`{"go": ...}`, `{"wander": [...]}`, `{"wait": ..., "pose": ..., "face": ...}`). Use these as examples when writing NPC test routines.

**Location:**
- Inputs live in `data/`. No separate fixture directory exists.

## Coverage

**Requirements:** None enforced. No coverage tool is configured.

**View Coverage:**
```bash
# Not available. Godot 4.7 does not provide built-in line coverage for GDScript.
```

## Test Types

**Unit Tests:**
- None. Candidates with the clearest seams are pure functions and data checks: the `KEEP_ROOMS` consistency check between `scripts/world.gd` and `tools/make_route_fixes.py`, and the `inside`, `segd`, and `area` geometry helpers in `tools/make_route_fixes.py`.

**Integration Tests:**
- None. Manual play-through in the editor is the only integration check. The main flow is `scripts/main.gd` starting the world, player, NPCs, UI, and decor together.

**E2E Tests:**
- Not used.

**Manual verification checklist (current practice):**
- Run the project (F5) and confirm `res://main.tscn` loads without errors in the Output panel.
- Confirm no `push_warning` about `data/route_fixes.json` appears. If it does, regenerate with `python3 tools/make_route_fixes.py`.
- Walk the player through the ticket desk, a West Wing room, and the Calder terrace (`scripts/main.gd` props) to check interaction prompts and the dialogue overlay in `scripts/ui.gd`.
- After changing `KEEP_ROOMS` in `scripts/world.gd`, update `KEEP` in `tools/make_route_fixes.py` and regenerate route fixes.

## Common Patterns

**Async Testing:**
- Not applicable. The only `await` in the game code is `await RenderingServer.frame_post_draw` in `scripts/main.gd`, which waits one rendered frame. Test code that needs a rendered frame should use the same await.

**Error Testing:**
- Not applicable. Error paths are verified by running the scene and checking the Output panel for `push_warning` messages.

## Recommended Starting Point (if adding tests)

- Install GUT or GdUnit4 under `addons/` and enable it in `project.godot`.
- Start with `tools/make_route_fixes.py` logic and the `KEEP_ROOMS` contract, which are deterministic and have no engine dependency.
- Next, `scripts/npc.gd` routine stepping with a stub world, and `scripts/player.gd` speed/yaw math with a stubbed input function.

---

*Testing analysis: 2026-12-04*
