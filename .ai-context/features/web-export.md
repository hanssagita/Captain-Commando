# Feature: Web export & hosting
<!-- Last updated: 2026-12-29 -->

## Where it lives
- `export_presets.cfg` preset "Web" (single-threaded, ETC2/ASTC, canvas resize adaptive, focus on start)
- `exclude_filter="tests/*, assets/specs/*, build/*"` keeps test code AND `build/` out of the shipped .pck
- Outputs: `build/web/` (release), `build/web-debug/` (debug, used by playtests)

## Key flows
- `python tools/loop/verify_gate.py --tier web` → debug + release export → artifact checks (no `index.worker.js`, pck ≤ 25 MB, total ≤ 60 MB) → local server on 127.0.0.1 → `playtest.mjs` for each plan in `toolchain.json` `web.plans`.
- Manual: `python -m http.server 8060 --directory build/web` → http://localhost:8060/index.html

## Conventions / gotchas
- `build/` must exist before export; the gate creates it.
- `build/*` MUST stay in `exclude_filter`: `build/` has no `.gdignore`, so Godot imports every evidence PNG (contact sheets, playtest captures) as a texture and `all_resources` ships them. Each gate run added MBs; the pck was observed at 27.3 MB (> 25 MB budget) on 2026-12-29 before the fix (that run was not retained as evidence). With the filter it is 0.9 MB.
- Release builds do not publish DebugBridge state, so playtests must target `build/web-debug`.
- Headless Edge renders through SwiftShader: boot ~3.3 s, ~5 fps. Correct, but useless for performance; use `--headed` or a phone.
- Baseline 2026-12-29: wasm ~32 MB (engine), pck small. Brotli/gzip on the host cuts the wasm to about a quarter.
- GitHub Pages deployment (`.github/workflows/deploy-pages.yml`, ADR 011): pushes to `main` (excluding docs/templates) and `workflow_dispatch` run `--tier fast`, export release `Web`, validate via `Gate.web_artifacts()`, delete any stray `*.import` files created inside `build/web/`, write `build/web/.nojekyll`, and deploy via `actions/deploy-pages@v5`.
- Because `build/` has no `.gdignore`, local `--import` runs after an export can drop `*.png.import` files inside `build/web/`; staging removes them before Pages upload.

## Related decisions
- [[001-compatibility-renderer]], [[002-single-threaded-web-export]], [[006-debug-bridge-state-protocol]], [[011-ci-cd-and-github-pages]]

## Project name
Project name `config/name` is "Oni Rush": it is the browser tab and exported page `<title>` (guarded by `test_main_scene::test_project_is_named_oni_rush`). It also names the `user://` folder under Godot app data; the game stores nothing there.
