# tools/loop: verification harness

Godot ignores this folder (`tools/.gdignore`); nothing here ships in the game.

| File | Role |
|---|---|
| `verify_gate.py` | the Checker: `--tier fast|code|asset|web|full|harness`, exit 0/1/2, evidence in `build/evidence/` |
| `run_loop.py` | loop state machine: `start / verify / status / finish / abort / guard` (`.loop/` state) |
| `toolchain.json` | tool paths, web settings, error patterns, diff exclusions, loop profiles, feature-note map |
| `looplib/` | `config` (paths), `proc` (run + log scan), `gates` (steps), `diff_budget` |
| `hooks/post_edit.py` | Claude Code PostToolUse hook: compile-check edited `.gd`, validate edited JSON |
| `contact_sheet.py` | preview tiles for the asset-evaluator (venv, Pillow) |
| `web/playtest.mjs` | Playwright browser playtest of the debug web build (see `web/README.md`) |
| `fixtures/` | inputs the checkers MUST reject (`--tier harness`). Never edit these to pass a gate. |

## Setup on a fresh machine
```powershell
# 1. Godot 4.8 + web export templates (see the project README), Blender 5.3, Python 3.12, Node 22+, MS Edge
# 2. Point toolchain.json at the binaries, or set ONI_GODOT / ONI_BLENDER / ONI_NODE
cd tools/loop/web; npm ci; cd ../../..
python -m venv tools/loop/.venv
tools/loop/.venv/Scripts/python -m pip install "Pillow>=10,<14" "numpy>=1.26"
godot --headless --path . --import
python tools/loop/verify_gate.py --tier harness   # must PASS: checkers work and can fail
python tools/loop/verify_gate.py --tier full      # baseline green
```
No Edge? Set `web.channel` to `chrome`, or to `chromium` after `npx playwright install chromium`.

## Tiers
| Tier | Steps | Typical time |
|---|---|---|
| fast | compile check, unit tests | 1 s |
| code | Godot version, import, compile, unit tests, 300-frame smoke boot with log scan | 4 s |
| asset | import, per spec: Blender validation + previews (exist, newer than GLB) + contact sheet; Godot asset tests | 9 s |
| web | import, debug + release export, artifact checks, each plan in `web.plans` (4 plans) | 190 s |
| full | code + asset + web | 55 s |
| harness | the runner, compile check, asset validator and playtest runner each FAIL on a fixture; then real suites | 8 s |

`--loop <id>` adds the loop's diff budget and action-surface check; `--budget N --base <ref>` sets them
directly. `--keep-going` runs every step after a failure. `--json` prints the summary.

## Adding a check
1. Add a step method to `looplib/gates.py` returning `StepResult` (never raise for a failed check).
2. Wire it into a tier in `verify_gate.py::plan_steps`.
3. Add a fixture that makes it FAIL and a `harness_steps` entry asserting it does (LH loop, human approval
   if it loosens anything). Record the decision in `.ai-context/decisions/`.
