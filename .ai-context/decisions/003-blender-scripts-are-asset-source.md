# ADR 003: Blender build scripts are the source of truth for 3D assets
- Date: 2026-12-29
- Status: Accepted

## Context
Agents cannot reliably edit binary `.blend` or `.glb` files, and hand-edits are not reviewable.

## Decision
Every shipped 3D asset is produced by a Python build script run headless
(`blender -b --python blender/<script>.py -- <project>`), which writes the GLB into
`assets/` and preview renders into `blender/previews/`. Each asset has `assets/specs/<id>.json`
with measurable budgets; `blender/validate_asset.py` and `tests/asset/test_assets.gd` enforce
them. `blender/` holds a `.gdignore`, so Godot never imports `.blend` files directly.

## Alternatives rejected
- Godot importing `.blend` directly — needs Blender on every machine that opens the project and
  hides export settings.
- Hand-modelling in the Blender UI — not reproducible by agents, not diffable.

## Consequences
- To change an asset: edit the build script, re-run it, re-render previews, run `--tier asset`.
- Never edit a GLB or its `.import` file by hand.
- Budgets come from measuring (`validate_asset.py --measure`), not guessing.

## Affected files / modules
- `blender/build_characters.py`, `blender/validate_asset.py`, `assets/specs/*.json`, `tests/asset/`
