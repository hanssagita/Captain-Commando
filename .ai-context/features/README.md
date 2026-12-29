# Feature Context Notes

One file per feature: `<feature-slug>.md`. Update the existing note when its code changes
(`run_loop.py finish` refuses to close a loop otherwise; mapping in `tools/loop/toolchain.json`).

```markdown
# Feature: <name>
<!-- Last updated: YYYY-MM-DD -->

## Where it lives
- Scripts / scenes / assets / tests: <paths>

## Key flows
- <flow> — <entry point> → <outcome>

## Tuning knobs
- <const or export> — <effect>

## Conventions / gotchas
- <concrete: file, symbol, symptom, fix>

## Tests
- <test file::test> — <what it pins down>

## Related decisions
- [[NNN-slug]] — <one line>
```

| Note | Covers |
|---|---|
| `hero-combat.md` | hero movement, jump, combo, hit-stop |
| `training-dummy.md` | damage receiver, KO/respawn (test target; no longer in main.tscn) |
| `touch-controls.md` | on-screen joystick and buttons |
| `camera.md` | side-view follow camera |
| `character-pipeline.md` | Blender → GLB → Godot asset flow and asset gate |
| `web-export.md` | web preset, export, hosting |
| `loop-harness.md` | test runner, gate, loop runner, DebugBridge, evidence |
