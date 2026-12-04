---
last_mapped_commit: 81857ce8bf88fdae2aabe14d8e43542e9a525a24
last_mapped_at: 2026-12-04
---
# External Integrations

**Analysis Date:** 2026-12-04

## Summary

The game has no runtime external integrations. It makes no network requests. It uses no `HTTPRequest`, `HTTPClient`, `WebSocketPeer`, `ENetMultiplayer`, or other networking API. A search of `scripts/*.gd`, `main.tscn`, and `node_3d.tscn` found no URLs. All world data is baked into `data/` and loaded from `res://` paths. The only external inputs are the upstream datasets used to generate that data, which are described below.

## APIs & External Services

**Network APIs:**
- Not used. No HTTP client, WebSocket, or multiplayer code exists in `scripts/`.

**Upstream data sources (build-time only, not called at runtime):**
- OpenStreetMap - building footprints. Source noted in the header comment of `scripts/world.gd`. Output is baked into `data/site.json` (`buildings` array with `id`, `name`, `kind`, `h`, `floor`, `roof_y`, `center`). Data is OpenStreetMap-derived, so attribution and licence terms (ODbL) apply to redistribution of the data files.
  - Auth: Not applicable
- Denmark national laser scan (elevation data) - ground height, building height, and colour. Output is baked into `data/height.bin`, `data/collide.bin`, `data/color.bin`, and the `terrain` and `lake` sections of `data/site.json`. The dataset is not named in the repo, so the exact source and licence should be confirmed.
  - Auth: Not applicable

## Data Storage

**Databases:**
- Not used. No database client, ORM, SQL, or key-value store is present.

**File Storage:**
- Local, read-only, bundled with the project. All game data is loaded via `res://` paths:
  - `res://data/site.json` - `FileAccess.get_file_as_string`, parsed with `JSON.parse_string` (`scripts/world.gd` line ~241)
  - `res://data/height.bin` - `FileAccess.get_file_as_bytes(...).to_float32_array()` (`scripts/world.gd` lines ~249, ~598)
  - `res://data/color.bin` - RGB8 image bytes (`scripts/world.gd` line ~600)
  - `res://data/collide.bin` - collision height field (`scripts/world.gd` line ~634)
  - `res://data/repairs.json` - wall repair list (`scripts/world.gd` line ~340)
  - `res://data/route_fixes.json` - route fix list (`scripts/world.gd` line ~401)
- Writes to disk: none. No `user://` paths, `FileAccess.WRITE`, or `DirAccess` writes exist. The in-game photo feature (`take_photo()` in `scripts/main.gd` line ~469) keeps captured images in memory as `ImageTexture` objects and displays them in the UI (`scripts/ui.gd`, `add_photo`). Photos are not saved to disk.

**Caching:**
- None. Godot's own `.godot/` cache is an editor artifact and is not application code.

## Authentication & Identity

**Auth Provider:**
- Not applicable. The game has no users, accounts, or sessions.

## Monitoring & Observability

**Error Tracking:**
- None. No crash reporting or telemetry SDK is present.

**Logs:**
- Godot's built-in output. `push_warning` is used for data-version mismatch in `scripts/world.gd` (`_route_fixes`, around line 404). No file logging.

## CI/CD & Deployment

**Hosting:**
- Not applicable. No hosting, storefront, or deployment configuration exists. No export presets (`export_presets.cfg`) were found.

**CI Pipeline:**
- None detected. No `.github/` directory, CI config file, or Dockerfile is present.

## Engine and Platform Services

These are provided by Godot and the OS, not by separate integrations:
- Rendering: Forward+ renderer. D3D12 is set for Windows in `project.godot` (`rendering_device/driver.windows`).
- Physics: Jolt Physics (`project.godot`, `[physics]`).
- Navigation: `NavigationServer3D` for NPC pathing (`scripts/world.gd` lines ~1460-1475, `nav_path` used by `scripts/npc.gd` line ~63).
- Input: keyboard and mouse via `Input` and `InputEvent*` in `scripts/player.gd`, `scripts/main.gd` (lines ~594-596), and `scripts/ui.gd`. Mouse capture is set via `Input.mouse_mode`.
- Debug detection: `OS.is_debug_build()` in `scripts/main.gd` (line ~584).
- Screen capture: `get_viewport().get_texture().get_image()` in `scripts/main.gd` (line ~473), used only for the in-game photo feature.

## Environment Configuration

**Required env vars:**
- None.

**Secrets location:**
- Not applicable. No API keys, tokens, or credentials are used. No `.env` or secrets files exist in the project.

## Webhooks & Callbacks

**Incoming:**
- None

**Outgoing:**
- None

## Maintenance Notes

- Regenerate derived data when source data changes:
  - Run `python3 tools/make_route_fixes.py` from the project root after editing `data/site.json`. It writes `data/route_fixes.json`.
  - Keep its `KEEP` list in step with `KEEP_ROOMS` in `scripts/world.gd`. `world.gd` warns at load time on mismatch.
  - `data/repairs.json` is also described as made from `site.json` and needs remaking if that file changes (comment in `scripts/world.gd`, `_repairs`). The generator for `repairs.json` is not in the repo.
- Attribution: the OSM-derived building data in `data/site.json` may require attribution if the project is distributed. Confirm the licence terms for the national laser-scan data before distribution.

---

*Integration audit: 2026-12-04*
