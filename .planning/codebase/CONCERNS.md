---
last_mapped_commit: 81857ce8bf88fdae2aabe14d8e43542e9a525a24
last_mapped_at: 2026-12-04
---
# Codebase Concerns

**Analysis Date:** 2026-12-04

## Tech Debt

**Repository has no version history:**
- Issue: `git status` reports the branch `main` has no commits, and every project file (`scripts/`, `data/`, `tools/`, `project.godot`, `main.tscn`) is untracked. Nothing can be diffed, reverted, or bisected.
- Files: `.git/` (no commits), `project.godot`, `scripts/`, `data/`
- Impact: Any accidental edit or deletion in `scripts/world.gd` (1495 lines) is unrecoverable. Regressions in generated geometry cannot be traced to a change.
- Fix approach: Make an initial commit once the tree is in a known-good state, then commit per change. Keep `.godot/` and `backup_*/` ignored (already in `.gitignore`).

**Oversized core script `world.gd`:**
- Issue: `scripts/world.gd` (1495 lines) handles terrain mesh and shader, collision height field, water, building extrusion, villa, solids, terrace, trees, repairs, route fixes, and navigation baking in one class.
- Files: `scripts/world.gd`
- Impact: Hard to review or change one subsystem without reading the whole file. Shared state (`body`, `rooms`, `walkable_footprints_cache`, `keepout`, `jamb_points`) is mutated by many `_`-prefixed builders, so build order matters implicitly.
- Fix approach: Split into focused helpers (for example `terrain.gd`, `water.gd`, `buildings.gd`, `trees.gd`, `route_fixes.gd`) that receive the `world` node. Keep `build()` as the single ordered entry point and document the order dependency (`_raise_ceilings` before `walkable_footprints`, `_buildings` before `_repairs` and `_route_fixes`).

**Duplicated room list across GDScript and Python:**
- Issue: The walkable-room list is defined twice: `KEEP_ROOMS` in `scripts/world.gd` (line 13) and `KEEP` in `tools/make_route_fixes.py` (line 6). `STAIRS` (the two stair pairs) exists only in the Python tool. The GDScript side only checks agreement at runtime.
- Files: `scripts/world.gd`, `tools/make_route_fixes.py`, `data/route_fixes.json`
- Impact: Adding or removing a room in one place without regenerating `data/route_fixes.json` produces wrong ramps, stairs, and closing walls. The only signal is a `push_warning` (`scripts/world.gd` line 403), which does not stop the game.
- Fix approach: Store the room list in `data/site.json` or a small shared JSON file read by both sides. Until then, treat "change `KEEP_ROOMS`" as a checklist item: update the Python constant and run `python3 tools/make_route_fixes.py` from the project root.

**Generated data has no generator in the repo:**
- Issue: Only `data/route_fixes.json` has a generator (`tools/make_route_fixes.py`). `data/site.json`, `data/repairs.json` (66 lintels, 116 bridges, 122 jambs), `data/height.bin`, `data/color.bin`, and `data/collide.bin` have no script that produces them. The header of `scripts/world.gd` says they come from OpenStreetMap and Denmark's national laser scan.
- Files: `data/repairs.json`, `data/site.json`, `data/height.bin`, `data/color.bin`, `data/collide.bin`, `scripts/world.gd` (header comment)
- Impact: The provenance of the hand-tuned repairs is not reproducible. If the source data is re-exported, the lintels, bridges, and jambs may no longer line up.
- Fix approach: Add the extraction scripts to `tools/` or document the manual steps in a README. Record the source dataset versions.

**Large binary and generated data committed to the tree:**
- Issue: About 3.3 MB of binary grids (`data/collide.bin` 1.0 MB, `data/color.bin` 0.99 MB, `data/height.bin` 1.3 MB) plus `data/site.json` (about 82 KB) are part of the project. `.gitattributes` sets `* text=auto eol=lf`, which does not mark `.bin` files as binary.
- Files: `data/*.bin`, `.gitattributes`
- Impact: Every regeneration adds a full copy of each binary to history. Line-ending normalization could be applied to binary data if the attribute is not scoped.
- Fix approach: Add `*.bin binary` to `.gitattributes`. Consider Git LFS if the grids are regenerated often.

**Hard-coded magic numbers scattered through the code:**
- Issue: Seeds (`1958` in `scripts/world.gd` and `scripts/main.gd`, `2026` in `scripts/decor.gd` and `scripts/expo.gd`), world bounds (`_bounds()` at `scripts/world.gd` line ~1453 and the nav filter AABB in `bake_navigation()`), `DESK_XZ`, and `lake_target` in `scripts/main.gd` are all literals.
- Files: `scripts/world.gd`, `scripts/main.gd`, `scripts/decor.gd`, `scripts/expo.gd`
- Impact: Moving the site or changing the terrain grid requires finding every literal. Changing a seed alters every generated texture and layout.
- Fix approach: Gather site-specific constants in one `const` block (or `site.json`) and reference them.

## Known Bugs and Failure Modes

**Stage numbers are unnamed integers:**
- Symptoms: Quest progress is a bare integer 0 to 7. `set_stage()` indexes `OBJ[s]` with no bounds check. `goal_for()` uses `match` with hard-coded cases. `_process()` uses the literal list `[0, 1, 2, 3, 4, 6, 7]` to decide when to show a map goal. `_record_photo()` checks `stage != 5`.
- Files: `scripts/main.gd` (`set_stage`, `goal_for`, `_process`, `_record_photo`)
- Trigger: Adding a stage or changing the order without updating every literal. Stage 5 (photo collection) and stage 6 (the terrace return) are easy to desynchronize.
- Workaround: None. Introduce an `enum Stage` and derive `OBJ` from it.

**Photo capture is not re-entrancy safe:**
- Symptoms: `take_photo()` awaits `RenderingServer.frame_post_draw` before reading the viewport. Both the Space key and a left click call it (`scripts/main.gd` `_unhandled_input`). Pressing again during the await starts a second capture.
- Files: `scripts/main.gd` (`take_photo`, `_unhandled_input`)
- Trigger: Rapid repeated Space presses or click-then-Space in photo mode.
- Workaround: None in code. Add a `capturing` flag that returns early.

**Silent failure when a navigation path is unavailable:**
- Symptoms: `world.nav_path()` returns an empty `PackedVector3Array` both when navigation is not ready and when no path exists (`scripts/world.gd`, `nav_path`). `NpcScript._begin_step()` retries only when `world.is_nav_ready` is false (`scripts/npc.gd`). If navigation is ready but the goal is unreachable, the visitor stands still with no log output.
- Files: `scripts/world.gd` (`nav_path`), `scripts/npc.gd` (`_begin_step`)
- Trigger: A routine goal placed inside a wall or a closed wing, or a wander point not on the baked mesh.
- Workaround: Check that every `go` and `wander` point in the NPC routines (`scripts/main.gd` `build_people`) lies on a walkable room.

**Possible teleport loop when the start position is underwater:**
- Symptoms: `_physics_process()` in `scripts/main.gd` moves the player to `last_safe` whenever the player is below the water level plus 0.15 m. `last_safe` only updates while `is_on_floor()` is true. If the player starts below water, or `last_safe` is never set above water, every frame resets the position.
- Files: `scripts/main.gd` (`_physics_process`, `last_safe`)
- Trigger: Spawn or a teleport into a low point. Not confirmed by running the project.
- Workaround: Initialize `last_safe` from a known dry spawn point and verify the spawn in `scripts/world.gd` (`site.json` `spawn`).

**Missing data files cause unguarded crashes:**
- Symptoms: `JSON.parse_string()` returns `null` on missing or malformed input, and the code indexes the result without checking (`fix["keep"]`, `fix["lintels"]`, `site["terrain"]`). `FileAccess.get_file_as_bytes()` returns an empty array on failure, and `to_float32_array()` then yields a size mismatch in `Image.create_from_data`.
- Files: `scripts/world.gd` (`build` line ~241, `_repairs` line ~340, `_route_fixes` line ~401, `_terrain` line ~598)
- Trigger: Missing or truncated `data/*.bin` or `data/*.json`, or a bad edit to a JSON file.
- Workaround: None. Add `push_error` and early return on a null parse or a byte-count mismatch (for example, `COLS * ROWS * 4` for `height.bin`, `COLS * ROWS * 3` for `color.bin`).

## Security Considerations

**No secrets or network access detected:**
- Risk: Low. No HTTP, socket, or credential code was found in `scripts/`. No `.env` or key files exist in the project root.
- Files: `scripts/`, `project.godot`
- Current mitigation: Data is local `res://` files only.
- Recommendations: Keep it that way. If an online data refresh is added, validate downloaded JSON and binary sizes before use.

**Debug inspection keys are gated correctly:**
- Risk: Low. Keys 7, 8, and 9 call `_viewpoint()` only when `OS.is_debug_build()` is true.
- Files: `scripts/main.gd` (`_unhandled_input`)
- Current mitigation: Build-type check.
- Recommendations: None needed. Keep the guard if the debug views change.

## Performance Bottlenecks

**Per-tree placement scans every footprint and solid:**
- Problem: `_tree_fit()` builds a list of all `closed_polys`, all kept walkable footprints, and all `solids` polygons for each tree, then loops over every edge.
- Files: `scripts/world.gd` (`_tree_fit`, `_trees`)
- Cause: The polygon list is rebuilt and scanned linearly for each of the tree points in `site.json` (`trees`).
- Improvement path: Build the polygon list once in `_trees()` and pass it in. Add a bounding-box grid to skip far polygons.

**Terrain collision bakes per cell with polygon tests:**
- Problem: `_terrain()` loops over every grid cell inside each walkable footprint's bounding box and calls `Geometry2D.is_point_in_polygon` and `poly_floor` for each.
- Files: `scripts/world.gd` (`_terrain`, lines ~634 to 650)
- Cause: Brute-force rasterization at 1 m resolution on a 513 by 513 height field.
- Improvement path: Rasterize each polygon once in scanline order, or cache `poly_floor` results. Measure startup time before and after.

**Terrain textures and shader material created twice:**
- Problem: The height and colour textures are created from images inside the loop `for apron in [false, true]`, so each texture is built twice.
- Files: `scripts/world.gd` (`_terrain`, lines ~597 to 602)
- Cause: The `ImageTexture` objects are created inside the loop rather than once outside it.
- Improvement path: Create `himg`, `cimg`, and both textures once before the loop and reuse them.

**Interactable list rebuilt every frame:**
- Problem: `interactables()` allocates a new array of dictionaries (one per NPC, prop, and expo spot) and `_process()` loops over it every frame to find the nearest target.
- Files: `scripts/main.gd` (`interactables`, `_process`)
- Cause: No cache; the list is derived from scene state each frame.
- Improvement path: Cache the list after `build_people()` and `expo.spots` are set, or refresh it on a timer like the room check (`place_timer`, 0.3 s).

**Large apron mesh:**
- Problem: The apron plane is 4400 by 4400 m with 274 by 274 subdivisions (`scripts/world.gd`, `_terrain`).
- Files: `scripts/world.gd`
- Cause: The surrounding ground is generated as a single mesh with a shader-defined height.
- Improvement path: Measure frame time on target hardware. Consider a coarser mesh or LOD for the outer ring.

**Navigation bake covers a large area at fine cell size:**
- Problem: `bake_navigation()` uses a 0.2 m cell and a 225 by 230 m filter box.
- Files: `scripts/world.gd` (`bake_navigation`)
- Cause: The cell size matches the 0.28 m agent capsule requirement.
- Improvement path: Bake asynchronously (already done) and profile the bake time. Visitors cannot move until `nav_ready` fires.

## Fragile Areas

**Route fixes depend on exact generated geometry:**
- Files: `data/route_fixes.json`, `tools/make_route_fixes.py`, `scripts/world.gd` (`_route_fixes`)
- Why fragile: Ramps, stairs, and closing walls are computed from sampled building edges (`0.05 m` steps) and a `0.2 m` wall-proximity test. Changing one footprint or wall in `site.json` shifts the sample points and the output.
- Safe modification: Regenerate with `python3 tools/make_route_fixes.py` from the project root, then load the project and check each stair and ramp in the editor.
- Test coverage: None automated.

**Relative paths in the Python tool:**
- Files: `tools/make_route_fixes.py`
- Why fragile: It opens `data/site.json` and writes `data/route_fixes.json` using paths relative to the current directory. It also prints debug output (`for r in report: print(r)`) and has no error handling. Running it from another folder fails or writes to the wrong place.
- Safe modification: Run only from the project root, as the header comment says. Resolve paths from `__file__` if the tool is moved.
- Test coverage: None.

**Unseeded randomness in NPC behaviour:**
- Files: `scripts/npc.gd` (lines ~32, 45, 60, 63, 67), `scripts/person.gd` (line ~33)
- Why fragile: NPCs use the global `randi()`, `randf()`, and `randf_range()`. Every other system uses a seeded `RandomNumberGenerator` (`scripts/main.gd`, `scripts/decor.gd`, `scripts/expo.gd`). Visitor routes and speeds differ on every run, so bugs in routing or interaction timing cannot be reproduced.
- Safe modification: Give each NPC its own `RandomNumberGenerator` seeded from its `id`, and use it in `setup()` and `_begin_step()`.
- Test coverage: None.

**String-keyed node and NPC lookups:**
- Files: `scripts/ui.gd` (`get_node("Toast")` at lines ~219 and ~247), `scripts/main.gd` (`npcs["karen"]`, `npcs["ida"]`, `npcs["bo"]`, `npcs["asta"]`, `npcs["henrik"]`, lines ~259, 341 to 352, 600)
- Why fragile: Renaming the node or an NPC id breaks the lookup at runtime. `npcs["henrik"]` at line ~259 assumes `build_people()` has already run.
- Safe modification: Store the `Toast` node in an `@onready var` and define NPC ids as constants.
- Test coverage: None.

**Pathing and collision depend on the baked navigation mesh and the height field:**
- Files: `scripts/world.gd` (`bake_navigation`, `_terrain`, `_repairs`), `scripts/npc.gd`
- Why fragile: Agent radius (0.4 m), max climb (0.45 m), and the 0.03 to 0.045 m floor lift must stay consistent with the stair and ramp geometry. The comment in `bake_navigation()` notes that door posts were a reason for the 0.4 m radius.
- Safe modification: Change these values together and rerun the route check in the editor. Watch for visitors stopping at doorways.
- Test coverage: None.

## Scaling Limits

**Single scene, single player, no persistence:**
- Current capacity: One player and about 10 NPCs plus visitors (`scripts/main.gd` `build_people`).
- Limit: All progress is held in memory in `main.gd` (`stage`, `photos`, `npcs`). Quitting loses the stage and the three photos.
- Scaling path: Save `stage` and the photo set to `user://` with `ConfigFile` or JSON when the stage changes, and restore in `_ready()`.

## Dependencies at Risk

**Godot 4.7 with Jolt Physics and Forward Plus:**
- Risk: `project.godot` pins `config/features=PackedStringArray("4.7", "Forward Plus")` and `3d/physics_engine="Jolt Physics"`. Rendering uses `ShaderRD` features (`.godot/shader_cache/`), which change between engine releases.
- Impact: Upgrading the engine may change shader compilation, navigation baking, or the `HeightMapShape3D` behaviour that the terrain collision depends on.
- Migration plan: Upgrade on a branch after the initial commit, and check the terrain collision and the route fixes first.

## Missing Critical Features

**No automated tests or CI:**
- Problem: No test scripts, no GUT or similar framework, no CI configuration, and no linter beyond `.editorconfig`.
- Blocks: Safe refactoring of `world.gd`, verifying that `data/route_fixes.json` still matches `KEEP_ROOMS`, and checking that data files load.

**No README or setup notes for data regeneration:**
- Problem: The regeneration steps for the data files are not written down (see Tech Debt above).
- Blocks: A second developer cannot rebuild the site data or the route fixes with confidence.

## Test Coverage Gaps

**Data consistency between GDScript and the Python tool:**
- What's not tested: That `KEEP_ROOMS` in `scripts/world.gd` equals `KEEP` in `tools/make_route_fixes.py` and the `keep` key in `data/route_fixes.json`.
- Files: `scripts/world.gd`, `tools/make_route_fixes.py`, `data/route_fixes.json`
- Risk: Silent wrong geometry after a room change.
- Priority: High

**Data file sizes and structure:**
- What's not tested: That `height.bin` holds 601 by 561 floats, `color.bin` holds 601 by 561 RGB triples, and `collide.bin` holds 513 by 513 floats. The sizes match today (1348644, 1011483, and 1052676 bytes), but nothing checks them.
- Files: `scripts/world.gd` (`build`, `_terrain`), `data/height.bin`, `data/color.bin`, `data/collide.bin`
- Risk: A regenerated file with a different grid crashes or misaligns the terrain without a clear error.
- Priority: High

**Quest flow and photo stages:**
- What's not tested: Transitions through stages 0 to 7, the three-photo requirement, and the photo re-entrancy case.
- Files: `scripts/main.gd`
- Risk: A stage can be skipped or stuck, and a player may not be able to finish.
- Priority: Medium

**NPC navigation reachability:**
- What's not tested: That every `go` and `wander` point in the NPC routines is on the baked navigation mesh.
- Files: `scripts/main.gd` (`build_people`), `scripts/npc.gd`, `scripts/world.gd` (`nav_path`)
- Risk: Visitors stand still with no feedback.
- Priority: Medium

---

*Concerns audit: 2026-12-04*
