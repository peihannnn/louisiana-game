---
last_mapped_commit: 81857ce8bf88fdae2aabe14d8e43542e9a525a24
last_mapped_at: 2026-12-04
---
# Technology Stack

**Analysis Date:** 2026-12-04

## Languages

**Primary:**
- GDScript (Godot scripting language) - all game logic, scene construction, UI, and procedural mesh generation in `scripts/*.gd` (about 3,900 lines across 9 files; largest are `scripts/world.gd` at 1,495 lines, `scripts/expo.gd` at 445, `scripts/main.gd` at 670)
- Godot Shading Language - embedded as string constants inside GDScript, e.g. `TERRAIN_SHADER` in `scripts/world.gd` (line ~543), built into `Shader` resources at runtime

**Secondary:**
- Python 3 - offline data-preparation tool only, `tools/make_route_fixes.py`. Uses only the standard library (`json`, `math`). Not part of the game runtime. Reads `data/site.json` and writes `data/route_fixes.json`. Its `KEEP` list must match `KEEP_ROOMS` in `scripts/world.gd`.
- Scene and resource text formats - `main.tscn`, `node_3d.tscn`, `project.godot`, `icon.svg`, `icon.svg.import`

## Runtime

**Environment:**
- Godot Engine 4.x. `project.godot` declares `config/features=PackedStringArray("4.7", "Forward Plus")`, so the target is Godot 4.7 with the Forward+ renderer.
- Config format is `config_version=5`, which is the Godot 4 project format.
- Game runtime is the Godot engine on the desktop. Windows is the only platform with an explicit override (`rendering_device/driver.windows="d3d12"` in `project.godot`). No mobile or web export presets were detected.

**Package Manager:**
- Godot has no package manager. The project has no `addons/` folder and no external plugins.
- Python tool dependencies: none (standard library only).
- Lockfile: Not applicable

## Frameworks

**Core:**
- Godot 4.x engine - scene tree, 3D rendering, physics, navigation, UI (`CanvasLayer`, `Control`)
  - Entry scene: `res://main.tscn` (set as `run/main_scene` in `project.godot`), root script `scripts/main.gd`
  - Main script preloads the subsystems: `scripts/world.gd`, `scripts/expo.gd`, `scripts/player.gd`, `scripts/npc.gd`, `scripts/ui.gd`, `scripts/decor.gd`, `scripts/westwing.gd`

**Testing:**
- Not detected. No GUT, gdUnit, or other test framework is present. No test files exist in the repository. `tools/` is excluded from the Godot import via `tools/.gdignore`.

**Build/Dev:**
- Godot Editor - project is opened and run from the editor. There is no separate build script.
- Godot export templates - not configured in the repo (no `export_presets.cfg` found).

## Key Dependencies

**Engine-provided subsystems used (no third-party packages):**
- Jolt Physics - selected via `[physics] 3d/physics_engine="Jolt Physics"` in `project.godot`
- Navigation - `NavigationServer3D` and `NavigationMesh` in `scripts/world.gd` (around lines 1460-1475). Cell size and height are set to 0.2 m, and `[navigation]` in `project.godot` sets defaults of 0.3 and 0.2.
- `FileAccess`, `JSON`, `Image`, `ImageTexture`, `HeightMapShape3D`, `PlaneMesh`, `ShaderMaterial`, `RenderingServer` - used for data loading, terrain, and photo capture

**Critical:**
- None outside the engine. The project is self-contained.

**Infrastructure:**
- Baked data files in `data/` loaded at runtime with `res://` paths:
  - `data/site.json` (about 82 KB) - terrain grid metadata, lake and Calder polygons, building footprints and heights
  - `data/height.bin` (about 1.3 MB) - terrain height field as float32
  - `data/color.bin` (about 1.0 MB) - terrain colour map, RGB8
  - `data/collide.bin` (about 1.1 MB) - collision height field as float32
  - `data/repairs.json` (about 14 KB) - wall lintels and posts to close gaps between footprints
  - `data/route_fixes.json` (about 1.5 KB) - ramps, stairs, and closing walls for the walking route

## Configuration

**Environment:**
- No environment variables are read. No `.env` file exists. `OS.get_environment` is not used.
- Runtime configuration is in `project.godot`:
  - Window: 1600 x 900, `window/stretch/mode="canvas_items"`, `window/stretch/aspect="expand"`
  - Physics: Jolt Physics
  - Navigation: cell size 0.3, cell height 0.2 (world code overrides to 0.2 at runtime)
  - Rendering: Forward Plus, D3D12 on Windows
- Hard-coded generation seed: `rng.seed = 1958` in `scripts/world.gd` (`build()`)
- Debug-only behaviour: `OS.is_debug_build()` in `scripts/main.gd` (line ~584) gates the West Wing inspection viewpoints on keys 7-9

**Editor and cache state:**
- `.godot/` - editor cache, shader cache, imported-resource cache. Listed in `.gitignore`.
- `.gitignore` also excludes `backup_*/` and `.DS_Store`.
- `.editorconfig` - UTF-8 charset, root-level only. No indentation or line-ending rule beyond that.
- `.gitattributes` - `* text=auto eol=lf`

**Build:**
- `project.godot` - the single engine configuration file
- `.godot/` - generated; not hand-edited
- `main.tscn`, `node_3d.tscn` - scene files
- `*.uid` files beside each script in `scripts/` - Godot resource UIDs, committed

## Data Provenance

- Building footprints come from OpenStreetMap, per the header comment in `scripts/world.gd` (lines 2-3). They are baked into `data/site.json`. The game does not fetch OSM data at runtime.
- Ground and building height data come from Denmark's national laser scan, also baked into `data/height.bin`, `data/collide.bin`, `data/color.bin`, and `data/site.json`. The source dataset is not named in the repo.
- Re-running `tools/make_route_fixes.py` is required if `data/site.json` changes. `world.gd` warns via `push_warning` when `data/route_fixes.json` was built for a different `KEEP_ROOMS` list. `data/repairs.json` must also be regenerated if the site data changes (per the comment in `scripts/world.gd`).

## Platform Requirements

**Development:**
- Godot 4.7 editor with Forward+ support
- Python 3 (3.12 detected on the development machine) for the optional route-fix tool
- Windows D3D12 or another driver supported by Godot's Forward+ renderer. macOS was the development OS (`darwin` in the environment).

**Production:**
- No deployment target. The project runs as a desktop Godot application. No export preset or server component is configured.

---

*Stack analysis: 2026-12-04*
