# Architecture Decision Records

Naming: `NNN-<kebab-slug>.md`, 3-digit, incrementing. Append-only; supersede instead of editing history.

```markdown
# ADR NNN: <short title>
- Date: YYYY-MM-DD
- Status: Accepted | Superseded by NNN | Rejected

## Context
<1–3 sentences: problem, constraint, driver>

## Decision
<chosen approach, 1–3 sentences>

## Alternatives rejected
- <approach> — <why not>

## Consequences
- <what this forces or forbids later>

## Affected files / modules
- <path> — <what>
```

| # | Decision |
|---|---|
| 001 | Compatibility renderer everywhere |
| 002 | Single-threaded web export, no COOP/COEP |
| 003 | Blender build scripts are the source of truth for 3D assets; specs hold budgets |
| 004 | Zero-dependency SceneTree test runner with error capture and fixed FPS |
| 005 | Loop harness lives in `tools/loop/`, stdlib Python + local Playwright |
| 006 | DebugBridge state protocol for playtests and agents |
| 007 | Maker-checker split: tiered gate, evaluator agents, human gates for art |
| 008 | Debug-only `?stage_start=N` skip (web debug builds) |
| 009 | Enemies use procedural poses, not rigs, until M3 |
| 010 | Physics layers and group-based attack slots |
| 012 | The project is Oni Rush: names, identifiers, and the brand guard |
