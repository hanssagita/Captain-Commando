# Feature: Loop harness (AI development flow)
<!-- Last updated: 2026-12-29 (plan query + repeat + brand tier) -->

## Where it lives
- Contract: `LOOP.md`; manual: `AGENTS.md`; skills: `.claude/skills/loop-engineering`, `.claude/skills/game-feature-flow`
- Gate: `tools/loop/verify_gate.py` + `tools/loop/looplib/` (config, proc, gates, diff_budget)
- Loop state machine: `tools/loop/run_loop.py` → `.loop/state.json`, `.loop/history.jsonl` (gitignored)
- Hooks: `tools/loop/hooks/post_edit.py` (compile check per edited .gd), `run_loop.py guard` (Stop hook)
- Godot tests: `tests/run_tests.gd`, `tests/framework/`, `tests/tools/compile_check.gd`
- Browser: `tools/loop/web/playtest.mjs`, `tools/loop/web/plans/*.json`
- Observability: `scripts/debug/debug_bridge.gd` (autoload)
- Self-test fixtures: `tools/loop/fixtures/` (never edit them to make a gate pass)
- Evidence: `build/evidence/<timestamp>-<tier>/` + `build/evidence/latest.json`

## Key flows
- Loop: `run_loop.py start --loop L1 --goal ...` → edit → `run_loop.py verify` (gate tier + diff budget vs loop base) → DECISION PASS / RETRY / STOP → reviewers → update notes → `run_loop.py finish [--commit]`.
- Gate tiers timing (2026-12-29): fast 1 s, code 4 s, asset 9 s, harness 8 s, web 40 s.

## Conventions / gotchas
- Godot exit codes ignore script errors: the runner captures them through a Logger, and the gate also scans logs for `SCRIPT ERROR` / `ERROR:`.
- Never load the running script itself with `CACHE_MODE_IGNORE` (compile_check skips itself; doing it corrupted the script and hung the run).
- `compile_check` skips hidden folders: `.agents/skills/**` contains sample `.gd` files that are not project code.
- A GDScript error inside `_initialize()` before `quit()` hangs Godot; gate steps have timeouts (exit 124 = timeout).
- Python output is line-buffered (`sys.stdout.reconfigure`) so progress shows when piped.
- The diff budget counts from the loop's `base_sha`, excludes binaries, `.import`, `.uid`, `*.md`, `.ai-context/`, `docs/`.
- Web plans (2026-12-29, T14b): `smoke.json` and `touch.json` walk to the first screen lock (`Stage.locked == true`), wait for `Enemy_1.x` to come close, hit it, and assert `Enemy_1.health < 60` (the old `Oni.health < 200` probe, same meaning). `touch.json` also asserts `Hero.health > 0` so its hit capture is not a death screen. Enemies are named `Enemy_<n>` by the StageManager (unique per run), so plans can address them. Press once per step (use `repeat` to mash, see below), space presses with `wait`, use generous `timeoutMs` (the browser runs at ~5 fps, about 0.7x game speed).
- Plan `query` (optional string, appended to the game URL, e.g. `stage_start=4` to skip to the last fight): only `[A-Za-z0-9_=&]`; anything else is `[SETUP]` exit 2, proven by the harness-tier self-test `selftest_playtest_rejects_bad_query` (the plan is written into the evidence dir at run time, no fixture touched). `report.json` `url` includes the query.
- Stage plans (T17; registered in `toolchain.json` `web.plans` by T18, so every web gate runs all four plans): `stage_end.json` (`?stage_start=4`: GO prompt in front of the gate -> walk -> `Stage.phase == END`, exact banner, hero clamped at x = 57) and `stage_fight.json` (`?stage_start=1`: lock, a hit lands, idle until `GAME_OVER`, DEFEATED prompt, J retry, scene reset). A blind button-masher cannot clear even encounter 1 (two Oni took the hero from 100 to 2 HP and it never turned to face the second), so no plan tries to win a fight: clearing and GO-after-fight stay covered by `test_stage_manager.gd` and the skip-to-gate plan shows the GO prompt.
- `feature_notes` (T18) also maps enemy scripts/scenes/stats to `enemy-ai.md`, `stage_manager.gd` to `stage-flow.md`, `hud.gd` to `hud.md` and `stage_dressing.gd` to `stage-dressing.md`, and `scenes/main.tscn` (Stage, Hud, Dressing wiring) to `stage-flow.md`; the old `scenes/enemy_oni.tscn` -> `training-dummy.md` entry was stale and is gone. Matching is a path prefix, so `scripts/enemy` covers `enemy.gd` and `enemy_stats.gd`.
- Plan race to avoid: a state key that depends on another node (e.g. `Hud.banner` after `Stage.phase == END`) can lag by a frame, so wait with `until`, do not `expect` right after the trigger (this failed once in the T-sign loop).
- Branding scan (`--tier brand`, `looplib/branding.py`, `toolchain.json` `branding`): fails on any tracked file or file name matching `branding.forbidden` (the retired project name in all spellings incl. the one-m typo, the old `CC_*` env names, the old `__cc_*` debug global, `cc-*` schema ids) unless it matches `branding.allow` (keep that list empty or minimal). The harness self-test `selftest_branding_scan_catches_retired_name` writes samples into the evidence dir (built by string concatenation so this repo stays clean). `.github/` is part of the LH action surface.
- DebugBridge global: the page state is `window.__oni_state` (the old name is gone; the brand scan guards it). `DebugBridge.init_script()` / `publish_script()` are static so a unit test can check the JS text (headless has no JavaScriptBridge).
- Brand scan is part of the `fast`, `code` and `full` tiers (R9), so every loop checks it. Archived plans and reports are sanitized (`<repo root>` for the old absolute path); the allow-list is `.claude/PRPs/plans/oni-rush-rebrand*` and ADR 012 only.
- Package and issue links (R6): `tools/loop/web/package.json` name is `oni-rush-loop-web`; the issue template contact links point at `hanssagita/Oni-Rush`.
- Plan step `repeat` (`{"times": 1..50, "steps": [flat]}`; no nesting): mash a button without listing each press; there is no conditional loop (`until` waits, `repeat` repeats blindly). `timeoutMs` belongs on the inner steps, not on the `repeat`. Bad repeat = `[SETUP]` exit 2, proven by `selftest_playtest_rejects_bad_repeat`.
- Gate gotcha: a `build/` folder without `.gdignore` made Godot import every evidence PNG and ship it in the pck (27 MB). `export_presets.cfg` now excludes `build/*` (see web-export.md); the diff budget counts file deletions, so removing a 40-line scene costs 40.
- Cross-platform tool resolution (ADR 011): `config.load()` locates tools lazily and `Toolchain.require(tool)` raises `SetupError` (exit 2) only when a step invokes that binary, so `--tier fast`/`code` work without Blender or Node. Explicitly setting `ONI_GODOT`/`ONI_BLENDER`/`ONI_NODE` to a nonexistent path does not silently fall back to `PATH`. `ONI_WEB_CHANNEL` overrides `web.channel` (Linux CI uses `chromium`; Windows default stays `msedge`). `ONI_PLAYTEST_TIMEOUT_SCALE` (passed to `playtest.mjs --timeout-scale`) scales only `until` wait deadlines and the `playtest` subprocess cap (CI sets `2.5` because Ubuntu SwiftShader runs ~1.8–1.9x slower than desktop). `ONI_PYTHON_VENV` overrides the venv Python, with automatic fallback to `tools/loop/.venv/bin/python` and then `sys.executable` when `PIL` is importable.

## Related decisions
- [[004-scenetree-test-runner]], [[005-loop-harness-location-and-tooling]], [[006-debug-bridge-state-protocol]], [[007-maker-checker-and-gates]], [[011-ci-cd-and-github-pages]]
