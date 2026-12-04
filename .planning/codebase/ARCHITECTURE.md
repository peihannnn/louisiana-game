---
last_mapped_commit: 81857ce8bf88fdae2aabe14d8e43542e9a525a24
last_mapped_at: 2026-12-04
---
<!-- refreshed: 2026-12-04 -->
# Architecture

**Analysis Date:** 2026-12-04

## System Overview

```text
┌──────────────────────────────────────────────────────────────────┐
│                  Entry: `main.tscn` → `Main` (Node3D)            │
│                  `scripts/main.gd` (orchestrator)                │
└───────┬──────────────┬──────────────┬──────────────┬─────────────┘
        │              │              │              │
        ▼              ▼              ▼              ▼
┌──────────────┐ ┌────────────┐ ┌────────────┐ ┌─────────────────┐
│ World        │ │ Exhibition │ │ West Wing  │ │ Decor           │
│ `world.gd`   │ │ `expo.gd`  │ │`westwing.gd│ │ `decor.gd`      │
│ terrain,     │ │ art, wall  │ │ timber     │ │ lamps, plants,  │
│ buildings,   │ │ labels,    │ │ interior   │ │ benches, cafe   │
│ nav, rooms   │ │ hanging    │ │ and props  │ │                 │
└──────┬───────┘ └─────┬──────┘ └─────┬──────┘ └────────┬────────┘
       │  shared: `world.mat()`, `world.room_by_id`, `world.body`│
       └───────────────┴──────────────┴─────────────────┘
                                │
        ┌───────────────────────┼────────────────────────┐
        ▼                       ▼                        ▼
┌──────────────────┐  ┌──────────────────┐   ┌────────────────────────┐
│ Actors           │  │ UI               │   │ Static data            │
│ `player.gd`      │  │ `ui.gd`          │   │ `data/site.json`       │
│ `npc.gd` +       │  │ (CanvasLayer:    │   │ `data/height.bin`      │
│ `person.gd`      │  │  dialog, toast,  │   │ `data/repairs.json`    │
│ (visual model)   │  │  map, photos)    │   │ `data/route_fixes.json`│
└──────────────────┘  └──────────────────┘   └────────────────────────┘
```

## Pattern Overview

**Overall:** Script-driven Godot 4.7 scene. A single near-empty scene file (`main.tscn`) attaches one orchestrator script; the entire world (geometry, materials, lights, actors, UI) is constructed procedurally at runtime from code and JSON/binary data in `data/`.

**Key Characteristics:**
- No external art assets: meshes, textures and materials are generated in GDScript (`world.gd` `mat()`, `textured_mat()`, `*_texture()` helpers; `expo.gd` `art_texture()`; `westwing.gd` `_panel()`).
- Composition by construction, not by node tree: builder objects are `RefCounted` (`decor.gd`, `expo.gd`, `westwing.gd`) or `Node3D` (`world.gd`) instantiated with `.new()` and wired together by `main.gd`.
- Data-driven geography: the museum plan comes from `data/site.json` (OpenStreetMap footprints, surveyed heights, walls, rooms). Terrain heights come from `data/height.bin` (float32 grid, `terrain.cols` × `terrain.rows` from `site.json`). `data/collide.bin` and `data/color.bin` are present in `data/` but are not loaded by any script read in this analysis.
- Single-threaded frame loop: all gameplay runs in `_process` / `_physics_process` on the main thread; no worker threads or `Thread` usage observed.
- Navigation: a `NavigationRegion3D`-style bake is triggered from `world.gd` (`bake_navigation()`, `_on_baked()`, `nav_path()`), and NPCs walk along paths returned by `world.nav_path()`.

## Layers

**Orchestration (scene root):**
- Purpose: Build order, shared state, per-frame interaction and stage progression.
- Location: `scripts/main.gd` (attached by `main.tscn`)
- Contains: `_ready()` build sequence, `set_stage()` / `goal_for()` story state, `interactables()` / `interact()` dispatch, `take_photo()` / `_photo_hit()`, sunlight and sky (`build_light()`, `_aim_sun()`), `sunset()`.
- Depends on: every other script in `scripts/`.
- Used by: nothing (root).

**Geography and environment:**
- Purpose: Terrain, water, buildings, walls, rooms, navigation mesh, collision.
- Location: `scripts/world.gd` (1495 lines, the largest module)
- Contains: `build()` pipeline, `room_at()` (point-to-room lookup), `ground_y()` / `terrain_y()`, `walkable_footprints()`, `_buildings()`, `_villa()`, `_terrace()`, `_trees()`, `bake_navigation()`, `nav_path()`.
- Depends on: `data/site.json`, `data/height.bin`, `data/repairs.json`, `data/route_fixes.json`.
- Used by: `main.gd`, `decor.gd`, `expo.gd`, `westwing.gd`, `player.gd` and `npc.gd` (via `world` reference passed to `setup()`).

**Content and display builders (RefCounted helpers):**
- `scripts/expo.gd` (`ExpoScript`): hangs exhibition art and labels. `hang_all()` places entries from `_slots()` and `_hang()`; `spots` are interactable art positions; `bench_spots` is consumed by decor.
- `scripts/westwing.gd` (`WestWingScript`): builds the West Wing interior with its own timber ceiling (`WW_CEILING` in `world.gd`, 4.4 m), tracks, bench, console and window panes. `viewpoint(k, bo)` returns camera positions.
- `scripts/decor.gd` (`DecorScript`): downlights, pendants, counters, benches, entrance, cafe and plants. Reads `world.fittings`, `world.jamb_points`, `world.keepout`.

**Actors:**
- `scripts/player.gd`: `CharacterBody3D` third-person controller with `SpringArm3D` camera. Collision layer 4, mask 1|2. Walk/run speeds are constants `WALK` and `RUN`.
- `scripts/npc.gd`: `CharacterBody3D` NPC (collision layer 2, mask 1). Walks a routine of `{"go"}`, `{"wander"}`, `{"wait"}` steps (documented at top of file), and holds a `person.gd` model.
- `scripts/person.gd`: `Node3D` procedural human (capsules, spheres, boxes). Can attach a camera or a framed photo as a prop (`set_prop_camera()`, `set_prop_frame()`).

**UI:**
- Purpose: Dialogue, choices, toasts, objective, interaction prompt, photo strip, end card, minimap.
- Location: `scripts/ui.gd` (`extends CanvasLayer`).
- Contains: `say(who, text, choices)`, `choose(i)`, `toast()`, `set_objective()`, `show_prompt()`, `add_photo()`, `show_end()`, `toggle_map()`, `_draw_map()`.
- Depends on: nothing in the game scripts; receives data by assignment (`ui.map_polys`, `ui.map_player`, `ui.map_yaw`, `ui.map_goal`) from `main.gd`.
- Used by: `main.gd`, `player.gd` indirectly through `main.gd`'s `player.frozen` flag.

## Data Flow

### Startup (Primary Path)

1. `main.tscn` instantiates `Main` (Node3D) with `scripts/main.gd` (`/Users/brooke/Desktop/coding demo/louisiana-game/main.tscn`).
2. `Main._ready()` (`scripts/main.gd:518`) seeds RNG (1958), calls `build_light()`, then creates `WorldScript` and calls `world.build()` (`scripts/world.gd:239`), which loads `res://data/site.json` and `res://data/height.bin`, then builds terrain, water, buildings, villa, repairs, route fixes, solids, terrace, trees, and bounds.
3. `ExpoScript.new(world)` followed by `hang_all()`; `WestWingScript.new(world, expo).build()`; `DecorScript.new(world).build(expo.bench_spots)`.
4. `_sculptures()` places outdoor sculptures; `UiScript` is added as a child; `_map_data()` feeds minimap polygons.
5. `PlayerScript` is positioned at `world.site["spawn"]`; `build_poi()` and `build_people()` add NPCs via `add_npc()`.
6. `world.bake_navigation()` builds the nav mesh; `set_stage(0)` sets the first objective.

### Per-Frame Interaction

1. `main.gd:_process()` (`scripts/main.gd:627`) sets `player.frozen = ui.is_talking()`, updates the minimap, throttles `world.room_at()` to every 0.3 s to update the place name.
2. It scans `interactables()` (NPCs, `props`, `expo.spots`) within each entry's radius `r`, preferring NPCs, and passes the label to `ui.show_prompt()`.
3. Key input: `main.gd:_unhandled_input()` (`scripts/main.gd:563`) routes 1–4 and E/Enter/Space to `ui.choose()` while dialogue is open; otherwise `interact()` runs.

### Story Progression

1. `set_stage(s)` (`scripts/main.gd:336`) updates `ui.set_objective(OBJ[s])` and `ui.map_goal = goal_for(s)`.
2. `interact(it)` (`scripts/main.gd:369`) dispatches NPC dialogue; end-of-talk callbacks `_end_talk(id)`, `_next_stage(id, s)`, `_accept_photos(id)`, `_coffee(id)`, `_finale(id)` advance stages.
3. `sunset()` (`scripts/main.gd:449`) and `_show_end_card()` (`scripts/main.gd:458`) close the sequence.

### Photography

1. `take_photo()` (`scripts/main.gd:469`) uses `photo_targets()` and `_photo_hit()` (`scripts/main.gd:481`) to find a subject, then `_record_photo(hit, tex)` (`scripts/main.gd:498`) stores it in `photos` and calls `ui.add_photo()`.

### Physics Safety Net

1. `main.gd:_physics_process()` (`scripts/main.gd:617`) returns the player to `last_safe` when `y < _water_at(p) + 0.15`, and records `last_safe` whenever the player is on the floor.

**State Management:**
- Story and progress state lives in `main.gd` (`stage`, `photos`, `poi`, `npcs`, `props`) as plain dictionaries and ints. There is no separate state store or save system.
- Per-NPC state lives on the NPC node (`npc.gd`: `step`, `path`, `wait_left`, `talking`).
- Shared static world data lives on the `world` node (`site`, `rooms`, `room_by_id`, `walls_by_room`, `keepout`, `jamb_points`, `fittings`, `mats`, `tex_cache`).

## Key Abstractions

**Room:**
- Purpose: A walkable area of the museum footprint used for placement, naming and minimap.
- Examples: `world.gd` `rooms` array entries `{id, name, poly, center}`; `room_by_id`; `KEEP_ROOMS` in `scripts/world.gd` (must match `tools/make_route_fixes.py`).
- Pattern: Dictionary records keyed by OpenStreetMap-style ids (e.g. `"185761312"` is the West Wing, `WEST_WING` constant).

**Material cache:**
- Purpose: Avoid duplicate `StandardMaterial3D` allocations.
- Examples: `scripts/world.gd` `mat()` (key defaults to color+roughness), `textured_mat()`; `decor.gd` `_mat()` and `_glow()` call `world.mat()` with `"decor_"` prefixed keys.
- Pattern: Keyed dictionary in `world.mats`.

**Routine step:**
- Purpose: Declarative NPC behaviour.
- Examples: `scripts/npc.gd` header comment; routines are supplied to `add_npc()` in `scripts/main.gd:207`.
- Pattern: Array of single-key dictionaries (`go`, `wander`, `wait`).

**Interactable:**
- Purpose: Anything the player can talk to or inspect.
- Examples: NPCs in `main.gd:interactables()`, `props` (sculptures, texts from `_sculptures()`), `expo.spots`.
- Pattern: Dictionary `{id, pos, label, r, title?, text?}`; `r` defaults to 2.3 m.

**Procedural builder:**
- Purpose: Encapsulate one visual area.
- Examples: `scripts/expo.gd`, `scripts/westwing.gd`, `scripts/decor.gd` (all `extends RefCounted`, constructor takes `w` the world).
- Pattern: `_init(w)` stores world; `build()` or `hang_all()` performs construction; helpers prefixed with `_`.

## Entry Points

**Main scene:**
- Location: `main.tscn` (`run/main_scene="res://main.tscn"` in `project.godot`)
- Triggers: Godot project run.
- Responsibilities: Attaches `scripts/main.gd`; everything else is created in `_ready()`.

**Input:**
- Location: `scripts/main.gd:_unhandled_input()` for dialogue and interaction keys; `scripts/player.gd:_unhandled_input()` for mouse look and movement input.

**Data loads:**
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

**What happens:** `scripts/world.gd` is 1495 lines and mixes terrain, water, buildings, walls, trees, navigation and collision in one class.
**Why it's wrong:** Changes to one concern require reading unrelated helpers, and the ordering in `build()` is implicit (`_raise_ceilings()` must precede `walkable_footprints_cache`; `_route_fixes()` depends on `_buildings()`).
**Do this instead:** Add new geography as a private method called from `build()` in `scripts/world.gd`, and keep its ordering comment-documented. For a new visual area, follow the builder pattern of `scripts/decor.gd` (new `RefCounted` file, constructed from `main.gd`) rather than growing `world.gd`.

### Story logic embedded in the orchestrator

**What happens:** Dialogue content and stage transitions are split between `main.gd`'s `interact()` / `_end_talk()` / `_next_stage()` chain and per-NPC `id` string matches.
**Why it's wrong:** Adding a character means editing several `match`/`if id ==` branches in `main.gd`, and the `OBJ` objective array must stay aligned with stage numbers.
**Do this instead:** Add new NPCs through `add_npc()` in `scripts/main.gd` and extend `goal_for()` and `interact()` together; keep stage indices in step with `OBJ`.

### Scripts that reach into each other's internals

**What happens:** `decor.gd` reads `world.site`, `world.jamb_points`, `world.keepout`, `world.room_by_id` and `world.WEST_WING` directly; `ui.gd` is fed by `main.gd` writing `ui.map_polys` and `ui.map_player`.
**Why it's wrong:** Public fields on `world` are a de facto API; renaming them breaks builders silently at runtime rather than at parse time.
**Do this instead:** Add accessor functions on `world.gd` (as `ground_y()` and `room_at()` already do) and call those rather than reading raw arrays from new code.

## Error Handling

**Strategy:** Minimal. Missing data fails by returning empty values (`JSON.parse_string` on missing file yields `null`, then `site["..."]` access errors at runtime); gameplay guards use defensive checks such as `if mobile_arm:` and `if world.boat:` in `main.gd`.

**Patterns:**
- Stuck-NPC recovery via `stuck` and `retry` timers in `scripts/npc.gd`.
- Off-map or water fallback via `last_safe` in `scripts/main.gd`.

## Cross-Cutting Concerns

**Logging:** `print` not observed in the scripts read; player-facing messages go through `ui.toast()`.
**Validation:** None formal; data is trusted as generated by `tools/make_route_fixes.py` and the surveyed JSON.
**Authentication:** Not applicable.

---

*Architecture analysis: 2026-12-04*
