# ADR 012: The project is Oni Rush
- Date: 2026-12-29
- Status: Accepted

## Context
The game is called Oni Rush, and the repository moved to `hanssagita/Oni-Rush`. The code and docs still used the
older working name (in full, and as the initials `CC`) in the Godot project name, the browser tab title, the GitHub
Pages URL, the CI and harness environment variables, the debug global and report schema ids.

## Decision
- Names: Godot `config/name` = "Oni Rush" (browser tab and exported page title); repo `hanssagita/Oni-Rush`; Pages URL
  `https://hanssagita.github.io/Oni-Rush/`.
- Identifiers: env vars `ONI_GODOT`, `ONI_BLENDER`, `ONI_NODE`, `ONI_WEB_CHANNEL`, `ONI_PYTHON_VENV`,
  `ONI_PLAYTEST_TIMEOUT_SCALE` (the old `CC_*` names are ignored, no fallback); page global `window.__oni_state`;
  report schema ids `oni-gate/1`, `oni-web-playtest/1`, `oni-godot-tests/1`, `oni-asset-gate/1`; loop-web package `oni-rush-loop-web`.
- Guard: `verify_gate --tier brand` (`toolchain.json` `branding`) fails on any tracked file or file name that contains the
  retired name, the old `CC_*` names, the old debug global or the old `cc-*` schema ids. Its self-test proves it can fail.
- Git history and the old GitHub Pages URL are not rewritten. The old Pages URL returns 404 and project Pages URLs do not redirect.

## Alternatives rejected
- Keep the `CC_*` names: they are the old name in initials, and the goal was no old name anywhere.
- Accept old names as an allow-list exception in the code: a scan that is allowed to hit makes the guard useless.
- Rewrite history with a force-push: breaks every clone and is never needed for names.

## Consequences
- Any future rename of the project, repo or Pages URL is a new ADR and must update `branding.forbidden` as well.
- Older ADRs (005, 006, 011) keep their history; their status lines say "superseded in part by ADR 012" and name-only changes are in this ADR.
- Plans and reports under `.claude/PRPs/` that predate the rename keep their original text, except where the rebrand plan says otherwise.

## Affected files / modules
- `project.godot`, `README.md`, `CONTRIBUTING.md`, `AGENTS.md`, `LOOP.md`, `.github/**`, `scripts/debug/debug_bridge.gd`,
  `tests/run_tests.gd`, `blender/validate_asset.py`, `tools/loop/**`, `tools/loop/web/**`
