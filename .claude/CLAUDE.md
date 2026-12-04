<!-- GSD:project-start source:PROJECT.md -->

## Project

**Louisiana Museum Walkthrough**

A third-person 3D walkthrough of the Louisiana Museum of Modern Art, built in Godot 4.7 and generated procedurally from code and baked data (OpenStreetMap footprints, surveyed terrain). The player explores the museum grounds and interior, talks to NPCs, takes photographs and progresses through an 8-stage story (stages 0-7) ending in a sunset finale, followed by free roam (stage 8). It is a portfolio demo: the first impression matters most.

**Core Value:** A visitor can play the walkthrough start to finish and be impressed by how it looks. If everything else fails, the full playthrough must work and the first minute must look good.

### Constraints

- **Tech stack**: Godot 4.7, GDScript — existing project; no rewrite
- **Audience**: Portfolio demo — visual polish and a working full playthrough take priority over new features
- **Performance**: Apple Silicon Mac, steady 30 fps acceptable at default settings; fast startup with a loading screen
- **Assets**: Visuals stay procedural. Exceptions approved: CC0 sound clips and one open-licence (OFL) font, all credited
- **Distribution**: Public GitHub repo plus a playable macOS build and a video — in-game credits and a data-licence check are required before release
- **Git**: Never commit or push without the user's explicit request (user CLAUDE.md rule)

<!-- GSD:project-end -->

<!-- GSD:stack-start source:codebase/STACK.md -->

## Technology Stack

## Languages

- GDScript (Godot scripting language) - all game logic, scene construction, UI, and procedural mesh generation in `scripts/*.gd` (about 3,900 lines across 9 files; largest are `scripts/world.gd` at 1,495 lines, `scripts/expo.gd` at 445, `scripts/main.gd` at 670)
- Godot Shading Language - embedded as string constants inside GDScript, e.g. `TERRAIN_SHADER` in `scripts/world.gd` (line ~543), built into `Shader` resources at runtime
- Python 3 - offline data-preparation tool only, `tools/make_route_fixes.py`. Uses only the standard library (`json`, `math`). Not part of the game runtime. Reads `data/site.json` and writes `data/route_fixes.json`. Its `KEEP` list must match `KEEP_ROOMS` in `scripts/world.gd`.
- Scene and resource text formats - `main.tscn`, `node_3d.tscn`, `project.godot`, `icon.svg`, `icon.svg.import`

## Runtime

- Godot Engine 4.x. `project.godot` declares `config/features=PackedStringArray("4.7", "Forward Plus")`, so the target is Godot 4.7 with the Forward+ renderer.
- Config format is `config_version=5`, which is the Godot 4 project format.
- Game runtime is the Godot engine on the desktop. Windows is the only platform with an explicit override (`rendering_device/driver.windows="d3d12"` in `project.godot`). No mobile or web export presets were detected.
- Godot has no package manager. The project has no `addons/` folder and no external plugins.
- Python tool dependencies: none (standard library only).
- Lockfile: Not applicable

## Frameworks

- Godot 4.x engine - scene tree, 3D rendering, physics, navigation, UI (`CanvasLayer`, `Control`)
- Not detected. No GUT, gdUnit, or other test framework is present. No test files exist in the repository. `tools/` is excluded from the Godot import via `tools/.gdignore`.
- Godot Editor - project is opened and run from the editor. There is no separate build script.
- Godot export templates - not configured in the repo (no `export_presets.cfg` found).

## Key Dependencies

- Jolt Physics - selected via `[physics] 3d/physics_engine="Jolt Physics"` in `project.godot`
- Navigation - `NavigationServer3D` and `NavigationMesh` in `scripts/world.gd` (around lines 1460-1475). Cell size and height are set to 0.2 m, and `[navigation]` in `project.godot` sets defaults of 0.3 and 0.2.
- `FileAccess`, `JSON`, `Image`, `ImageTexture`, `HeightMapShape3D`, `PlaneMesh`, `ShaderMaterial`, `RenderingServer` - used for data loading, terrain, and photo capture
- None outside the engine. The project is self-contained.
- Baked data files in `data/` loaded at runtime with `res://` paths:

## Configuration

- No environment variables are read. No `.env` file exists. `OS.get_environment` is not used.
- Runtime configuration is in `project.godot`:
- Hard-coded generation seed: `rng.seed = 1958` in `scripts/world.gd` (`build()`)
- Debug-only behaviour: `OS.is_debug_build()` in `scripts/main.gd` (line ~584) gates the West Wing inspection viewpoints on keys 7-9
- `.godot/` - editor cache, shader cache, imported-resource cache. Listed in `.gitignore`.
- `.gitignore` also excludes `backup_*/` and `.DS_Store`.
- `.editorconfig` - UTF-8 charset, root-level only. No indentation or line-ending rule beyond that.
- `.gitattributes` - `* text=auto eol=lf`
- `project.godot` - the single engine configuration file
- `.godot/` - generated; not hand-edited
- `main.tscn`, `node_3d.tscn` - scene files
- `*.uid` files beside each script in `scripts/` - Godot resource UIDs, committed

## Data Provenance

- Building footprints come from OpenStreetMap, per the header comment in `scripts/world.gd` (lines 2-3). They are baked into `data/site.json`. The game does not fetch OSM data at runtime.
- Ground and building height data come from Denmark's national laser scan, also baked into `data/height.bin`, `data/collide.bin`, `data/color.bin`, and `data/site.json`. The source dataset is not named in the repo.
- Re-running `tools/make_route_fixes.py` is required if `data/site.json` changes. `world.gd` warns via `push_warning` when `data/route_fixes.json` was built for a different `KEEP_ROOMS` list. `data/repairs.json` must also be regenerated if the site data changes (per the comment in `scripts/world.gd`).

## Platform Requirements

- Godot 4.7 editor with Forward+ support
- Python 3 (3.12 detected on the development machine) for the optional route-fix tool
- Windows D3D12 or another driver supported by Godot's Forward+ renderer. macOS was the development OS (`darwin` in the environment).
- No deployment target. The project runs as a desktop Godot application. No export preset or server component is configured.

<!-- GSD:stack-end -->

<!-- GSD:conventions-start source:CONVENTIONS.md -->

## Conventions

## Naming Patterns

- GDScript files are `snake_case.gd`, one script per concern, all under `scripts/` (e.g. `scripts/player.gd`, `scripts/world.gd`, `scripts/westwing.gd`).
- Each script has a Godot-generated `.uid` sidecar (e.g. `scripts/player.gd.uid`). Keep these committed alongside their script; never hand-edit them.
- Data files are lowercase `snake_case.json` or `.bin` under `data/` (e.g. `data/route_fixes.json`, `data/site.json`).
- Python helper scripts are `snake_case.py` under `tools/` (e.g. `tools/make_route_fixes.py`).
- `snake_case` for all functions: `build_light()`, `_aim_sun()`, `nav_path()`, `_route_fixes()`.
- Private helpers are prefixed with a single underscore: `_box()`, `_label()`, `_key_hint()`, `_begin_step()`, `_sculptures()`.
- Lifecycle methods use Godot's names: `_ready()`, `_init()`, `_physics_process(delta)`, `_unhandled_input(event)`.
- Public `build_*` methods are used for construction steps (`build_light`, `build` in `scripts/world.gd` and `scripts/decor.gd`).
- Cross-script helpers are sometimes called with an underscore name anyway (e.g. `world._box(...)` from `scripts/main.gd`). Follow the existing usage when calling them, but prefer a non-underscore name for any new helper that other scripts must call.
- `snake_case` for locals and members: `place_timer`, `lake_target`, `talk_target`, `face_after`.
- Private members are rare; use `_` prefix only for true internals.
- Short, domain-specific names are normal in this codebase: `cl` (calder level), `dsc` (disc spec), `bk`, `hgt`, `sp`, `tpos`.
- Booleans are often bare adjectives or states: `frozen`, `talking`, `carrying`, `photo_mode`, `is_nav_ready`, `shadows`.
- `UPPER_SNAKE_CASE` in every script: `WALK`, `RUN` (`scripts/player.gd`), `KEEP_ROOMS`, `WW_CEILING`, `CEILING_RAISE` (`scripts/world.gd`), `MAP_SIZE`, `MAP_LO` (`scripts/ui.gd`).
- Colour constants use a `C_` prefix in world and scene-building scripts: `C_RED`, `C_BLACK` (`scripts/main.gd`), `C_WHITE`, `C_TIMBER`, `C_POST`, `C_STONE` (`scripts/world.gd`).
- UI palette constants are unprefixed: `PAPER`, `INK`, `RED` (`scripts/ui.gd`).
- Preloaded scripts use `PascalCase` constants with a `Script` suffix: `const PlayerScript := preload("res://scripts/player.gd")` (see the block at the top of `scripts/main.gd`).
- Named types are not declared with `class_name` in the current scripts. Scripts are referenced by preload constant (`PersonScript`, `NpcScript`) and by `extends` only.
- Signals are `snake_case` past-tense or state names: `signal dialog_closed` (`scripts/ui.gd`), `signal nav_ready` (`scripts/world.gd`).
- Enum-like values use Godot built-ins (`Input.MOUSE_MODE_CAPTURED`, `Environment.TONE_MAPPER_AGX`, `KEY_SHIFT`); no custom enums were found.

## Code Style

- Tabs for indentation in all `.gd` files (the editor default for GDScript). Do not mix in spaces.
- `.editorconfig` sets only `root = true`, `charset = utf-8` for `[*]`. It does not set indent size or line length, so match the existing tab style.
- Files end with a trailing newline; Git normalises line endings to LF (`.gitattributes`: `* text=auto eol=lf`).
- No formatter config is committed (no `.gdformat`, `gdlint`, prettier or similar). Formatting is manual and follows the Godot editor's default layout.
- Lines are long: several long single-line `Dictionary` literals and `props.append({...})` calls span 150-250 characters (see `scripts/main.gd`, `_sculptures`). Wrapping is used when a call is genuinely multi-line; continuation lines are indented with one extra tab.
- Multi-element arrays and dictionaries are written inline when short and wrapped across lines with a trailing comma style when long (`KEEP_ROOMS` in `scripts/world.gd`).
- No linter configured. Rely on Godot's built-in script warnings in the editor.
- Inferred locals use `:=` where the type is obvious: `var d := sun_dir.lerp(...)`, `var cap := CapsuleShape3D.new()`.
- Explicit types are used for members and when inference would be unclear: `var sun: DirectionalLight3D`, `var path: PackedVector3Array`, `var jamb_points: Array[Vector2] = []`.
- Untyped members are common for scene references that are assigned in `_ready()`: `var model`, `var world`, `var ui`. Prefer adding a type when introducing new members.
- Positions in world space are written as literal `Vector3(x, y, z)` in place. World axes are documented at the top of `scripts/world.gd`: x east, z south, y up, metres, sea level at y = 0.

## Import Organization

- Resource paths use Godot's `res://` scheme everywhere: `res://scripts/player.gd`, `res://data/route_fixes.json`, `res://main.tscn`.
- Never use absolute filesystem paths in scripts.
- Scripts are loaded with `const X := preload("res://scripts/x.gd")` at file top, not `load()` at runtime.

## Section Dividers

## Documentation Comments

- File header: a `##` block directly under `extends`, one to three lines, describing the script's job (e.g. `scripts/player.gd`: "The player: third-person walking with a follow camera that never goes through walls.").
- Routine/format docs: multi-line `##` comments document data formats inline (see `scripts/npc.gd` header, which lists the routine step dictionary shapes).
- Function docs: a single `##` line above the function when the purpose is not obvious (e.g. `## t = 0: a warm late afternoon ...` above `_aim_sun`).
- Inline `#` comments explain intent and tuning choices, often with the reason: `# a neutral fill mixed with the sky, so rooms under a roof never fall to black` (`scripts/main.gd`).
- Keep the documentation in the voice of the project: plain, British-leaning English spelling is used for prose in comments and UI text.

## Error Handling

- Null checks before use: `if goal != null:`, `if face_after != null and path.is_empty():` (`scripts/npc.gd`).
- Empty-collection checks before indexing: `if routine.is_empty(): return`, `if path.is_empty() and not world.is_nav_ready:` (`scripts/npc.gd`).
- Readiness flags instead of exceptions: `is_nav_ready` in `scripts/world.gd` gates `nav_path()` callers; callers that get an empty path set a retry timer (`retry = 1.5` in `scripts/npc.gd`) rather than failing.
- Data validation with a warning, not a crash: `push_warning("data/route_fixes.json was made for a different KEEP_ROOMS list; regenerate it")` in `scripts/world.gd` `_route_fixes()`.
- Defensive dictionary access: `s.get("face", null)`, `s.has("wait")` before reading keys from routine dictionaries.
- Early returns for guard conditions: `if not ui.is_talking() and not player.photo_mode:` style conditions appear throughout `scripts/main.gd`.
- `await` is used for frame-synchronised work: `await RenderingServer.frame_post_draw` (`scripts/main.gd`).
- `assert()` is not used anywhere.
- `push_error()` is not used; warnings use `push_warning()`.
- No custom exception types or error-code enums exist.
- Guard external data reads (JSON, `.bin`) with a presence or length check and emit `push_warning` for recoverable problems.
- If you need the navigation map, check `world.is_nav_ready` first; do not assume `nav_path()` returns a non-empty path.

## Logging

- Use `push_warning()` for recoverable data mismatches (see the `KEEP_ROOMS` check in `scripts/world.gd`).
- Debug `print()` is not used in committed scripts.

## Comments

- Explain units, coordinate frames, and data contracts (e.g. the axes note in `scripts/world.gd`, the routine step shapes in `scripts/npc.gd`).
- Explain tuning constants and why a value was chosen (`# a neutral fill ...`, `# ceiling_raise` rationale in `scripts/world.gd`).
- Explain cross-file coupling: `KEEP_ROOMS` in `scripts/world.gd` must match `KEEP` in `tools/make_route_fixes.py`. Keep both comments in place when editing either.
- Do not restate what the code obviously does.

## Function Design

- Large builder functions are common in `scripts/world.gd` (about 1,500 lines) and `scripts/main.gd` (about 670 lines). New scene-building logic should be split into a named function per object group, following the `_sculptures()` and `build_light()` pattern.
- Positional parameters with type hints where helpful: `func setup(_id: String, _name: String, look: Dictionary, _routine: Array, _world) -> void`.
- Leading underscore on parameters that are intentionally unused in some code paths or shadow a member name (`_id`, `_name` in `scripts/npc.gd`).
- Optional parameters have literal defaults: `func _box(bg: Color, radius: int = 6, pad: int = 14)` (`scripts/ui.gd`).
- Functions that build nodes return the node or nothing: `func _node(pos: Vector3, rot_y: float = 0.0) -> Node3D` (`scripts/person.gd`).
- Use `-> void` explicitly on functions with no return value.
- Empty results are returned as empty collections (`return []`), not null, where a collection is expected.
- Use `clampf`, `lerpf`, `absf`, `minf`, `maxf`, `move_toward`, `lerp_angle` for typed float math; the `f`-suffixed built-ins are the convention.

## Module Design

- Scripts expose behaviour through public methods and `signal`s; there are no `@export` variables in the current scripts. Tuning values are `const` at the top of the file (e.g. `WALK := 2.3`, `RUN := 6.0` in `scripts/player.gd`).
- Scene-building is delegated to `RefCounted` helper scripts: `scripts/decor.gd`, `scripts/expo.gd`, `scripts/westwing.gd`. These are instantiated with `new()` and given a reference to the world (`_init(w)` pattern).
- Node-tree scripts (`CharacterBody3D`, `Node3D`, `CanvasLayer`) are used for runtime objects: `scripts/player.gd`, `scripts/npc.gd`, `scripts/ui.gd`.
- Shared helpers such as `mat(...)` and `_box(...)` live on `scripts/world.gd` and are called from other scripts through the `world` reference.
- Not used. Scripts are loaded directly by `preload`.

## Material and Node Creation

- Materials are cached by key: `world.mat(col, rough, key)` returns a shared `StandardMaterial3D` from `mats` (`scripts/world.gd`). Pass a stable `key` string when the same look is reused; omit it only for one-off colours.
- Build geometry through the `_box(parent, pos, size, material, collide, ...)` helper rather than hand-building `MeshInstance3D` for simple boxes.
- Colours are written as hex strings in `Color("rrggbb")` or as `Color.from_hsv(...)` for generated variation.

## Data-Driven Content

- Layout and content come from `data/*.json` and `data/*.bin` via `res://`. Do not hard-code building footprints in scripts; add or regenerate data and update the loader.
- Regenerate `data/route_fixes.json` with `python3 tools/make_route_fixes.py` from the project folder when `KEEP_ROOMS` changes. The script reads `data/site.json` and writes route fixes; it must match `KEEP_ROOMS` in `scripts/world.gd`.
- Parse JSON with `JSON.parse_string(FileAccess.get_file_as_string("res://..."))` (see `scripts/world.gd`).

## Python Helper Conventions (`tools/`)

- Single-file scripts with a header comment stating purpose and the run command from the project folder.
- Compact style: multiple statements per line with `;` and dense comprehensions are used; keep new helpers readable but match the local density when editing.
- Paths are relative to the project root (`open('data/site.json')`), so run them from the project folder.

## Version Control Conventions

- `.gitignore` excludes `backup_*/`, `.godot/`, and `.DS_Store`. Do not commit backup folders or editor cache.
- Do not add `backup_*/` folders as sources of truth; they are snapshots only.

<!-- GSD:conventions-end -->

<!-- GSD:architecture-start source:ARCHITECTURE.md -->

## Architecture

## System Overview

```text

```

## Pattern Overview

- No external art assets: meshes, textures and materials are generated in GDScript (`world.gd` `mat()`, `textured_mat()`, `*_texture()` helpers; `expo.gd` `art_texture()`; `westwing.gd` `_panel()`).
- Composition by construction, not by node tree: builder objects are `RefCounted` (`decor.gd`, `expo.gd`, `westwing.gd`) or `Node3D` (`world.gd`) instantiated with `.new()` and wired together by `main.gd`.
- Data-driven geography: the museum plan comes from `data/site.json` (OpenStreetMap footprints, surveyed heights, walls, rooms). Terrain heights come from `data/height.bin` (float32 grid, `terrain.cols` × `terrain.rows` from `site.json`). `data/collide.bin` and `data/color.bin` are present in `data/` but are not loaded by any script read in this analysis.
- Single-threaded frame loop: all gameplay runs in `_process` / `_physics_process` on the main thread; no worker threads or `Thread` usage observed.
- Navigation: a `NavigationRegion3D`-style bake is triggered from `world.gd` (`bake_navigation()`, `_on_baked()`, `nav_path()`), and NPCs walk along paths returned by `world.nav_path()`.

## Layers

- Purpose: Build order, shared state, per-frame interaction and stage progression.
- Location: `scripts/main.gd` (attached by `main.tscn`)
- Contains: `_ready()` build sequence, `set_stage()` / `goal_for()` story state, `interactables()` / `interact()` dispatch, `take_photo()` / `_photo_hit()`, sunlight and sky (`build_light()`, `_aim_sun()`), `sunset()`.
- Depends on: every other script in `scripts/`.
- Used by: nothing (root).
- Purpose: Terrain, water, buildings, walls, rooms, navigation mesh, collision.
- Location: `scripts/world.gd` (1495 lines, the largest module)
- Contains: `build()` pipeline, `room_at()` (point-to-room lookup), `ground_y()` / `terrain_y()`, `walkable_footprints()`, `_buildings()`, `_villa()`, `_terrace()`, `_trees()`, `bake_navigation()`, `nav_path()`.
- Depends on: `data/site.json`, `data/height.bin`, `data/repairs.json`, `data/route_fixes.json`.
- Used by: `main.gd`, `decor.gd`, `expo.gd`, `westwing.gd`, `player.gd` and `npc.gd` (via `world` reference passed to `setup()`).
- `scripts/expo.gd` (`ExpoScript`): hangs exhibition art and labels. `hang_all()` places entries from `_slots()` and `_hang()`; `spots` are interactable art positions; `bench_spots` is consumed by decor.
- `scripts/westwing.gd` (`WestWingScript`): builds the West Wing interior with its own timber ceiling (`WW_CEILING` in `world.gd`, 4.4 m), tracks, bench, console and window panes. `viewpoint(k, bo)` returns camera positions.
- `scripts/decor.gd` (`DecorScript`): downlights, pendants, counters, benches, entrance, cafe and plants. Reads `world.fittings`, `world.jamb_points`, `world.keepout`.
- `scripts/player.gd`: `CharacterBody3D` third-person controller with `SpringArm3D` camera. Collision layer 4, mask 1|2. Walk/run speeds are constants `WALK` and `RUN`.
- `scripts/npc.gd`: `CharacterBody3D` NPC (collision layer 2, mask 1). Walks a routine of `{"go"}`, `{"wander"}`, `{"wait"}` steps (documented at top of file), and holds a `person.gd` model.
- `scripts/person.gd`: `Node3D` procedural human (capsules, spheres, boxes). Can attach a camera or a framed photo as a prop (`set_prop_camera()`, `set_prop_frame()`).
- Purpose: Dialogue, choices, toasts, objective, interaction prompt, photo strip, end card, minimap.
- Location: `scripts/ui.gd` (`extends CanvasLayer`).
- Contains: `say(who, text, choices)`, `choose(i)`, `toast()`, `set_objective()`, `show_prompt()`, `add_photo()`, `show_end()`, `toggle_map()`, `_draw_map()`.
- Depends on: nothing in the game scripts; receives data by assignment (`ui.map_polys`, `ui.map_player`, `ui.map_yaw`, `ui.map_goal`) from `main.gd`.
- Used by: `main.gd`, `player.gd` indirectly through `main.gd`'s `player.frozen` flag.

## Data Flow

### Startup (Primary Path)

### Per-Frame Interaction

### Story Progression

### Photography

### Physics Safety Net

- Story and progress state lives in `main.gd` (`stage`, `photos`, `poi`, `npcs`, `props`) as plain dictionaries and ints. There is no separate state store or save system.
- Per-NPC state lives on the NPC node (`npc.gd`: `step`, `path`, `wait_left`, `talking`).
- Shared static world data lives on the `world` node (`site`, `rooms`, `room_by_id`, `walls_by_room`, `keepout`, `jamb_points`, `fittings`, `mats`, `tex_cache`).

## Key Abstractions

- Purpose: A walkable area of the museum footprint used for placement, naming and minimap.
- Examples: `world.gd` `rooms` array entries `{id, name, poly, center}`; `room_by_id`; `KEEP_ROOMS` in `scripts/world.gd` (must match `tools/make_route_fixes.py`).
- Pattern: Dictionary records keyed by OpenStreetMap-style ids (e.g. `"185761312"` is the West Wing, `WEST_WING` constant).
- Purpose: Avoid duplicate `StandardMaterial3D` allocations.
- Examples: `scripts/world.gd` `mat()` (key defaults to color+roughness), `textured_mat()`; `decor.gd` `_mat()` and `_glow()` call `world.mat()` with `"decor_"` prefixed keys.
- Pattern: Keyed dictionary in `world.mats`.
- Purpose: Declarative NPC behaviour.
- Examples: `scripts/npc.gd` header comment; routines are supplied to `add_npc()` in `scripts/main.gd:207`.
- Pattern: Array of single-key dictionaries (`go`, `wander`, `wait`).
- Purpose: Anything the player can talk to or inspect.
- Examples: NPCs in `main.gd:interactables()`, `props` (sculptures, texts from `_sculptures()`), `expo.spots`.
- Pattern: Dictionary `{id, pos, label, r, title?, text?}`; `r` defaults to 2.3 m.
- Purpose: Encapsulate one visual area.
- Examples: `scripts/expo.gd`, `scripts/westwing.gd`, `scripts/decor.gd` (all `extends RefCounted`, constructor takes `w` the world).
- Pattern: `_init(w)` stores world; `build()` or `hang_all()` performs construction; helpers prefixed with `_`.

## Entry Points

- Location: `main.tscn` (`run/main_scene="res://main.tscn"` in `project.godot`)
- Triggers: Godot project run.
- Responsibilities: Attaches `scripts/main.gd`; everything else is created in `_ready()`.
- Location: `scripts/main.gd:_unhandled_input()` for dialogue and interaction keys; `scripts/player.gd:_unhandled_input()` for mouse look and movement input.
- Location: `scripts/world.gd:build()` (`site.json`, `height.bin`); `scripts/world.gd:_repairs()` and `_route_fixes()` (`data/repairs.json`, `data/route_fixes.json`).

## Architectural Constraints

- **Threading:** Single-threaded. All construction runs synchronously inside `Main._ready()`, which will block the first frame until the world and nav bake complete. No `Thread` or `WorkerThreadPool` use observed.
- **Global state:** Autoload is not configured (`project.godot` has no `[autoload]` section). Module-level state is held on instances passed by reference; `world.gd` holds `mats` and `tex_cache` as caches shared by all builders.
- **Circular imports:** Builders reference `world` and each other through `main.gd` only (`westwing.gd` receives `expo`). `world.gd` does not preload other game scripts; no circular `preload` chains observed.
- **Coordinate system:** x east, z south, y up, metres, sea level y = 0 (documented in `scripts/world.gd` header). Keep new code consistent with this.
- **Data coupling:** `KEEP_ROOMS` in `scripts/world.gd` must match the `KEEP` list in `tools/make_route_fixes.py`; `data/route_fixes.json` is generated from that tool. Changing one without the other desynchronises the walking route.
- **Hard-coded identifiers:** Room ids like `"185761312"` and `"185761305"` appear in several files (`world.gd`, `westwing.gd`, `decor.gd`, `main.gd`) rather than in one shared constant.
- **Fixed render/physics setup:** Physics engine is Jolt (`project.godot` `[physics]`); rendering uses Forward Plus with `canvas_items` stretch.

## Anti-Patterns

### Monolithic world builder

### Story logic embedded in the orchestrator

### Scripts that reach into each other's internals

## Error Handling

- Stuck-NPC recovery via `stuck` and `retry` timers in `scripts/npc.gd`.
- Off-map or water fallback via `last_safe` in `scripts/main.gd`.

## Cross-Cutting Concerns

<!-- GSD:architecture-end -->

<!-- GSD:skills-start source:skills/ -->

## Project Skills

No project skills found. Add skills to any of: `.claude/skills/`, `.agents/skills/`, `.cursor/skills/`, `.github/skills/`, or `.codex/skills/` with a `SKILL.md` index file.
<!-- GSD:skills-end -->

<!-- GSD:workflow-start source:GSD defaults -->

## GSD Workflow Enforcement

Before using Edit, Write, or other file-changing tools, start work through a GSD command so planning artifacts and execution context stay in sync.

Use these entry points:
- `/gsd-fast` for a trivial task inline, with no subagents and no PLAN.md
- `/gsd-quick` for small fixes, doc updates, and ad-hoc tasks
- `/gsd-debug` for investigation and bug fixing
- `/gsd-execute-phase` for planned phase work

Do not make direct repo edits outside a GSD workflow unless the user explicitly asks to bypass it.
<!-- GSD:workflow-end -->

<!-- GSD:profile-start -->

## Developer Profile

> Profile not yet configured. Run `/gsd-profile-user` to generate your developer profile.
> This section is managed by `generate-claude-profile` -- do not edit manually.
<!-- GSD:profile-end -->
