# AI Context & Durable Memory

Long-lived knowledge for humans and AI agents working on Captain Commando ("Oni Rush").
Read before acting; update after every completed loop. Never leave a loop without promoting what it taught.

| Path | What | When to read | When to write |
|---|---|---|---|
| `skill-map.md` | which agent skills to load per task type | at the start of every task | when a skill is added, renamed or proven wrong for a task |
| `decisions/NNN-*.md` | Architecture Decision Records (ADRs) | before changing anything they list in "Affected files" | when a loop makes a structural / technical choice |
| `features/*.md` | where each feature lives, key flows, gotchas | before touching that feature | whenever that feature's code changes (enforced by `run_loop.py finish`) |

Rules
- One feature note per feature; update it, never duplicate it.
- ADRs are append-only. To reverse one, write a new ADR and mark the old one `Superseded by NNN`.
- Gotchas must be concrete (file, symbol, symptom, fix). "Be careful with X" is not a gotcha.
- Mapping from code paths to feature notes lives in `tools/loop/toolchain.json` (`feature_notes`).
