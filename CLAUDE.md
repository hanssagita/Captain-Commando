@AGENTS.md

# Claude Code specifics
- Skills: `/loop-engineering` (one bounded loop) and `/game-feature-flow` (feature → spec → loops) live in
  `.claude/skills/`. Domain skills: see `.ai-context/skill-map.md`.
- Reviewer agents (spawn with the Agent tool, give them only the diff / evidence paths, not your reasoning):
  `godot-reviewer`, `asset-evaluator`, `playtest-evaluator` in `.claude/agents/`.
- No Claude Code hooks are installed (`.claude/settings.json` does not exist). Run the checks by hand:
  `python tools/loop/verify_gate.py --tier fast` after each edit, and `python tools/loop/run_loop.py verify`
  before finishing any loop. `tools/loop/hooks/post_edit.py` is ready if hooks are added later.
- Prefer the gate's summary lines over raw logs; open the evidence log only for the failed step.
