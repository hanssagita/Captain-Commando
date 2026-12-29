# ADR 005: Loop harness lives in tools/loop/, stdlib Python + local Playwright
- Date: 2026-12-29
- Status: Accepted (names only: superseded in part by ADR 012)

## Context
The generic loop scaffold writes `scripts/verify_gate.py`, but `scripts/` holds game GDScript,
and its diff budget exempts untracked `scripts/*`, so new game code would escape the budget.

## Decision
All harness code lives in `tools/loop/` (with `tools/.gdignore`, so Godot never imports or
exports it). Gate and loop runner are stdlib-only Python. Browser playtests use Playwright
installed locally in `tools/loop/web/` (devDependency, never shipped) and drive the system
Microsoft Edge (`channel: msedge`) headless with SwiftShader WebGL 2. Image tools (Pillow) run
from the venv at `tools/loop/.venv`. Machine paths sit in `tools/loop/toolchain.json`, with
env overrides `ONI_GODOT`, `ONI_BLENDER`, `ONI_NODE`.

## Alternatives rejected
- Global Playwright install — not reproducible.
- Downloading Playwright's Chromium — about 150 MB; Edge is already installed.
- Bash runner script — the main shell is Windows; Python runs everywhere.

## Consequences
- Fresh clone setup: `npm install` in `tools/loop/web`, create the venv (see `tools/loop/README.md`).
- Headless browser FPS is CPU-rendered (~5 fps) and NOT a performance signal; measure performance
  headed (`--headed`) or on a device. `minFps` stays 0 in gate plans.

## Affected files / modules
- `tools/loop/**`, `tools/.gdignore`, `.gitignore`
