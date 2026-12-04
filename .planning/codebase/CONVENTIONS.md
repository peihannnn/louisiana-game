---
last_mapped_commit: 81857ce8bf88fdae2aabe14d8e43542e9a525a24
last_mapped_at: 2026-12-04
---
# Coding Conventions

**Analysis Date:** 2026-12-04

## Naming Patterns

**Files:**
- GDScript files are `snake_case.gd`, one script per concern, all under `scripts/` (e.g. `scripts/player.gd`, `scripts/world.gd`, `scripts/westwing.gd`).
- Each script has a Godot-generated `.uid` sidecar (e.g. `scripts/player.gd.uid`). Keep these committed alongside their script; never hand-edit them.
- Data files are lowercase `snake_case.json` or `.bin` under `data/` (e.g. `data/route_fixes.json`, `data/site.json`).
- Python helper scripts are `snake_case.py` under `tools/` (e.g. `tools/make_route_fixes.py`).

**Functions:**
- `snake_case` for all functions: `build_light()`, `_aim_sun()`, `nav_path()`, `_route_fixes()`.
- Private helpers are prefixed with a single underscore: `_box()`, `_label()`, `_key_hint()`, `_begin_step()`, `_sculptures()`.
- Lifecycle methods use Godot's names: `_ready()`, `_init()`, `_physics_process(delta)`, `_unhandled_input(event)`.
- Public `build_*` methods are used for construction steps (`build_light`, `build` in `scripts/world.gd` and `scripts/decor.gd`).
- Cross-script helpers are sometimes called with an underscore name anyway (e.g. `world._box(...)` from `scripts/main.gd`). Follow the existing usage when calling them, but prefer a non-underscore name for any new helper that other scripts must call.

**Variables:**
- `snake_case` for locals and members: `place_timer`, `lake_target`, `talk_target`, `face_after`.
- Private members are rare; use `_` prefix only for true internals.
- Short, domain-specific names are normal in this codebase: `cl` (calder level), `dsc` (disc spec), `bk`, `hgt`, `sp`, `tpos`.
- Booleans are often bare adjectives or states: `frozen`, `talking`, `carrying`, `photo_mode`, `is_nav_ready`, `shadows`.

**Constants:**
- `UPPER_SNAKE_CASE` in every script: `WALK`, `RUN` (`scripts/player.gd`), `KEEP_ROOMS`, `WW_CEILING`, `CEILING_RAISE` (`scripts/world.gd`), `MAP_SIZE`, `MAP_LO` (`scripts/ui.gd`).
- Colour constants use a `C_` prefix in world and scene-building scripts: `C_RED`, `C_BLACK` (`scripts/main.gd`), `C_WHITE`, `C_TIMBER`, `C_POST`, `C_STONE` (`scripts/world.gd`).
- UI palette constants are unprefixed: `PAPER`, `INK`, `RED` (`scripts/ui.gd`).
- Preloaded scripts use `PascalCase` constants with a `Script` suffix: `const PlayerScript := preload("res://scripts/player.gd")` (see the block at the top of `scripts/main.gd`).

**Types and classes:**
- Named types are not declared with `class_name` in the current scripts. Scripts are referenced by preload constant (`PersonScript`, `NpcScript`) and by `extends` only.
- Signals are `snake_case` past-tense or state names: `signal dialog_closed` (`scripts/ui.gd`), `signal nav_ready` (`scripts/world.gd`).
- Enum-like values use Godot built-ins (`Input.MOUSE_MODE_CAPTURED`, `Environment.TONE_MAPPER_AGX`, `KEY_SHIFT`); no custom enums were found.

## Code Style

**Indentation and whitespace:**
- Tabs for indentation in all `.gd` files (the editor default for GDScript). Do not mix in spaces.
- `.editorconfig` sets only `root = true`, `charset = utf-8` for `[*]`. It does not set indent size or line length, so match the existing tab style.
- Files end with a trailing newline; Git normalises line endings to LF (`.gitattributes`: `* text=auto eol=lf`).

**Formatting:**
- No formatter config is committed (no `.gdformat`, `gdlint`, prettier or similar). Formatting is manual and follows the Godot editor's default layout.
- Lines are long: several long single-line `Dictionary` literals and `props.append({...})` calls span 150-250 characters (see `scripts/main.gd`, `_sculptures`). Wrapping is used when a call is genuinely multi-line; continuation lines are indented with one extra tab.
- Multi-element arrays and dictionaries are written inline when short and wrapped across lines with a trailing comma style when long (`KEEP_ROOMS` in `scripts/world.gd`).

**Linting:**
- No linter configured. Rely on Godot's built-in script warnings in the editor.

**Type annotations:**
- Inferred locals use `:=` where the type is obvious: `var d := sun_dir.lerp(...)`, `var cap := CapsuleShape3D.new()`.
- Explicit types are used for members and when inference would be unclear: `var sun: DirectionalLight3D`, `var path: PackedVector3Array`, `var jamb_points: Array[Vector2] = []`.
- Untyped members are common for scene references that are assigned in `_ready()`: `var model`, `var world`, `var ui`. Prefer adding a type when introducing new members.

**Constant vs. literal vectors:**
- Positions in world space are written as literal `Vector3(x, y, z)` in place. World axes are documented at the top of `scripts/world.gd`: x east, z south, y up, metres, sea level at y = 0.

## Import Organization

**Order:**
1. `extends` line first (always the first line of every script).
2. A `##` doc comment block describing the script.
3. `signal` declarations.
4. `const` declarations, including `preload` lines.
5. `var` declarations (grouped by purpose, with inline `#` comments for each).
6. Lifecycle and public methods, then private helpers.

Example: `scripts/main.gd` opens with `extends Node3D`, then `## ...` docs, then `const ... := preload(...)`, then `const C_RED := Color(...)`, then `var world`, `var npcs := {}`, etc.

**Path Aliases:**
- Resource paths use Godot's `res://` scheme everywhere: `res://scripts/player.gd`, `res://data/route_fixes.json`, `res://main.tscn`.
- Never use absolute filesystem paths in scripts.

**Preloads:**
- Scripts are loaded with `const X := preload("res://scripts/x.gd")` at file top, not `load()` at runtime.

## Section Dividers

Long scripts are split into sections with a comment divider line of the form:

```gdscript
# ---------------------------------------------------------------- materials and shapes
```

Examples: `scripts/world.gd` (`materials`, `loading`, `ground`, `the map`), `scripts/ui.gd` (`shell`, `art`, `light`, `the map`), `scripts/main.gd` (`light and sky`, `sculptures outside`, `people`, `the story`, `start`).

Add a new divider when starting a distinct group of functions; keep the dash run so the label column lines up with neighbouring dividers.

## Documentation Comments

- File header: a `##` block directly under `extends`, one to three lines, describing the script's job (e.g. `scripts/player.gd`: "The player: third-person walking with a follow camera that never goes through walls.").
- Routine/format docs: multi-line `##` comments document data formats inline (see `scripts/npc.gd` header, which lists the routine step dictionary shapes).
- Function docs: a single `##` line above the function when the purpose is not obvious (e.g. `## t = 0: a warm late afternoon ...` above `_aim_sun`).
- Inline `#` comments explain intent and tuning choices, often with the reason: `# a neutral fill mixed with the sky, so rooms under a roof never fall to black` (`scripts/main.gd`).
- Keep the documentation in the voice of the project: plain, British-leaning English spelling is used for prose in comments and UI text.

## Error Handling

**Patterns in use:**
- Null checks before use: `if goal != null:`, `if face_after != null and path.is_empty():` (`scripts/npc.gd`).
- Empty-collection checks before indexing: `if routine.is_empty(): return`, `if path.is_empty() and not world.is_nav_ready:` (`scripts/npc.gd`).
- Readiness flags instead of exceptions: `is_nav_ready` in `scripts/world.gd` gates `nav_path()` callers; callers that get an empty path set a retry timer (`retry = 1.5` in `scripts/npc.gd`) rather than failing.
- Data validation with a warning, not a crash: `push_warning("data/route_fixes.json was made for a different KEEP_ROOMS list; regenerate it")` in `scripts/world.gd` `_route_fixes()`.
- Defensive dictionary access: `s.get("face", null)`, `s.has("wait")` before reading keys from routine dictionaries.
- Early returns for guard conditions: `if not ui.is_talking() and not player.photo_mode:` style conditions appear throughout `scripts/main.gd`.
- `await` is used for frame-synchronised work: `await RenderingServer.frame_post_draw` (`scripts/main.gd`).

**Not used:**
- `assert()` is not used anywhere.
- `push_error()` is not used; warnings use `push_warning()`.
- No custom exception types or error-code enums exist.

**Guidelines for new code:**
- Guard external data reads (JSON, `.bin`) with a presence or length check and emit `push_warning` for recoverable problems.
- If you need the navigation map, check `world.is_nav_ready` first; do not assume `nav_path()` returns a non-empty path.

## Logging

**Framework:** Godot's built-in `push_warning()` and the editor Output panel. No logging library.

**Patterns:**
- Use `push_warning()` for recoverable data mismatches (see the `KEEP_ROOMS` check in `scripts/world.gd`).
- Debug `print()` is not used in committed scripts.

## Comments

**When to comment:**
- Explain units, coordinate frames, and data contracts (e.g. the axes note in `scripts/world.gd`, the routine step shapes in `scripts/npc.gd`).
- Explain tuning constants and why a value was chosen (`# a neutral fill ...`, `# ceiling_raise` rationale in `scripts/world.gd`).
- Explain cross-file coupling: `KEEP_ROOMS` in `scripts/world.gd` must match `KEEP` in `tools/make_route_fixes.py`. Keep both comments in place when editing either.

**When NOT to comment:**
- Do not restate what the code obviously does.

**JSDoc/TSDoc:** Not applicable. GDScript uses `##` doc comments as described above.

## Function Design

**Size:**
- Large builder functions are common in `scripts/world.gd` (about 1,500 lines) and `scripts/main.gd` (about 670 lines). New scene-building logic should be split into a named function per object group, following the `_sculptures()` and `build_light()` pattern.

**Parameters:**
- Positional parameters with type hints where helpful: `func setup(_id: String, _name: String, look: Dictionary, _routine: Array, _world) -> void`.
- Leading underscore on parameters that are intentionally unused in some code paths or shadow a member name (`_id`, `_name` in `scripts/npc.gd`).
- Optional parameters have literal defaults: `func _box(bg: Color, radius: int = 6, pad: int = 14)` (`scripts/ui.gd`).

**Return Values:**
- Functions that build nodes return the node or nothing: `func _node(pos: Vector3, rot_y: float = 0.0) -> Node3D` (`scripts/person.gd`).
- Use `-> void` explicitly on functions with no return value.
- Empty results are returned as empty collections (`return []`), not null, where a collection is expected.

**Vector and float helpers:**
- Use `clampf`, `lerpf`, `absf`, `minf`, `maxf`, `move_toward`, `lerp_angle` for typed float math; the `f`-suffixed built-ins are the convention.

## Module Design

**Exports:**
- Scripts expose behaviour through public methods and `signal`s; there are no `@export` variables in the current scripts. Tuning values are `const` at the top of the file (e.g. `WALK := 2.3`, `RUN := 6.0` in `scripts/player.gd`).

**Composition:**
- Scene-building is delegated to `RefCounted` helper scripts: `scripts/decor.gd`, `scripts/expo.gd`, `scripts/westwing.gd`. These are instantiated with `new()` and given a reference to the world (`_init(w)` pattern).
- Node-tree scripts (`CharacterBody3D`, `Node3D`, `CanvasLayer`) are used for runtime objects: `scripts/player.gd`, `scripts/npc.gd`, `scripts/ui.gd`.
- Shared helpers such as `mat(...)` and `_box(...)` live on `scripts/world.gd` and are called from other scripts through the `world` reference.

**Barrel Files:**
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

---

*Convention analysis: 2026-12-04*
