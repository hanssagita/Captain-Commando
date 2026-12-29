# Browser playtests

`playtest.mjs` drives the **debug** web export in Microsoft Edge (headless, SwiftShader WebGL 2),
sends real keyboard / touch input, and asserts on game state published by `DebugBridge`
(`window.__oni_state`, ADR 006). The gate starts and stops the local server itself; to run by hand:

```powershell
python -m http.server 8060 --bind 127.0.0.1 --directory build/web-debug
cd tools/loop/web
node playtest.mjs --url http://127.0.0.1:8060/index.html --plan plans/smoke.json --out ../../../build/evidence/manual-01 [--headed]
```

Exit 0 = plan finished, no console/page/network errors, no blank capture. 1 = failure (see
`report.json`, `_failure.png`). 2 = setup error (bad plan, no browser, `--out` already exists).

## Plan format
```json
{"viewport": [1280, 720], "touch": false, "minFps": 0, "query": "stage_start=4", "steps": [ ... ]}
```
`query` (optional) is appended to the game URL; letters, digits, `_ = &` only; anything else is a setup error (exit 2). The debug-only `stage_start=N` skips ahead (see `.ai-context/features/stage-flow.md`). `report.json` records the final URL.
| Step | Meaning |
|---|---|
| `{"focus": true}` | click the canvas so it gets keyboard focus (keyboard plans need it) |
| `{"down": "KeyD"}` / `{"up": "KeyD"}` | hold / release a key (`KeyboardEvent.code` names) |
| `{"hold": ["KeyJ", 70]}` | press for N ms (≥ ~4 frames so a physics tick sees it) |
| `{"wait": 120}` | sleep N ms (prefer `until`) |
| `{"until": {"path": "Hero.x", "op": ">", "value": 0.5}, "timeoutMs": 6000}` | poll state until true |
| `{"expect": [{"path": "time_scale", "op": "==", "value": 1}]}` | assert now |
| `{"capture": "02_combo"}` | screenshot + state snapshot; fails if the frame is blank |
| `{"repeat": {"times": 6, "steps": [ ... ]}}` | run the inner steps N times (1..50; flat: no nested repeat). Use it to mash a button instead of listing every press |
| `{"touchTap": [fx, fy, ms]}` | tap at canvas fractions |
| `{"touchDrag": {"from": [fx, fy], "to": [fx, fy], "ms": 300, "holdMs": 1000}}` | finger drag (joystick) |

Ops: `> < >= <= == !=`. Paths: node name from the `debug_state` group + key, or top-level `frame`,
`fps`, `time_scale`, `ready`. Any step may carry `"note"`.

Rules
- Every new plan ends with an `expect`/`until` and a `capture` after the last input.
- Press once per combo step; the hero's input buffer is a single bool (inside `repeat`, add a `wait` after each `hold`, e.g. 250 ms as in `smoke.json`; `timeoutMs` goes on the inner steps).
- Headless FPS is about 5 (CPU rendering). Leave `minFps` at 0 in gate plans; measure with `--headed`.
- Add a plan to `toolchain.json` `web.plans` to make it part of the gate.
