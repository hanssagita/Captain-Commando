# Implementation Report: Oni Rush rebrand

## Summary
The project now carries only the Oni Rush name: the Godot project name (browser tab and exported page title), the
repository and Pages links, the harness and CI environment variables (`ONI_*`), the debug global (`window.__oni_state`),
the report schema ids (`oni-*`), the loop package name, the agent and skill descriptions, the docs and the archives.
A brand guard (`verify_gate --tier brand`) runs in the fast, code and full gates so the old name cannot come back.
Gameplay, art and stage content are unchanged.

## Assessment vs Reality
| Metric | Predicted (Plan) | Actual |
|---|---|---|
| Complexity | Medium | Medium; one extra loop (R5 restarted under the correct loop) |
| Tickets | 11 (R1-R11) | 9 loops committed (R1-R9); R10 push and R11 GitHub settings wait on the owner |
| Confidence | 8/10 | CI and the live Pages page are not verified yet (no gh, workflows cannot run locally) |

## Tasks Completed
| # | Task | Status | Notes |
|---|---|---|---|
| R1 | Brand scan + `.github/` in the LH surface | Done | red first (~100 hits), self-tested |
| R2 | `ONI_*` env vars, `oni-*` schema ids | Done | self-test: `ONI_*` honoured, retired names ignored |
| R3a/b/c | Debug global `window.__oni_state` | Done | three steps so the web gate stayed green at each commit |
| R4 | Asset gate schema id | Done | |
| R5 | Project name "Oni Rush" | Done | first tried as L4; the runner refused (project.godot is outside L4), aborted and redone as L1 |
| R6 | Package name, issue-template links | Done | `npm ci --dry-run` checks the lockfile |
| R7 | Agents, skills, AGENTS, LOOP, README of .ai-context, ADR 012 | Done | ADRs 005/006/011 marked "superseded in part by 012" |
| R8 | README, CONTRIBUTING | Done | |
| R9 | Archives sanitized, brand guard in fast/code/full | Done | |
| R10 | Remote, push, CI and live check | **Waiting** | needs your OK to push |
| R11 | GitHub About, Pages source, external links | **Owner** | see checklist below |

## Validation Results
| Level | Status | Notes |
|---|---|---|
| Brand scan | Pass | 0 hits outside the two allow-listed files |
| Full gate | Pass | `build/evidence/20261229-231158-full`: unit + asset + export + 4 browser playtests |
| Harness self-tests | Pass | incl. branding, env-name and bad-query/repeat checks |
| Exported title | Pass | `<title>Oni Rush` in both `build/web` and `build/web-debug` |
| Independent reviewers | Pass | godot-reviewer on each loop; fact-check on the ADR/docs |

## Deviations from Plan
- R5 ran as L1 instead of L4 (the plan said L4; `project.godot` sits in the L1 surface).
- R3 needed three loops and a note correction, as planned.
- The brand guard's allow-list contains the rebrand plan (both locations) and ADR 012 only.
- Two old identifiers were not renamed by design: git history (commit messages and the old remote URL in old commits) and the Godot local `.godot/` cache, which regenerates.

## Issues Encountered
- A bracket-search bug in a JSON edit broke `toolchain.json`; fixed by hand and re-validated.
- The brand scan first matched its own pattern list; the pattern was rewritten to avoid self-matches.
- A plan assertion raced the HUD by one frame earlier in the project (fixed in an earlier loop); not related to this rename.

## Next Steps (owner)
- [ ] Approve pushing `main` to `origin` after pointing `origin` at `hanssagita/Oni-Rush.git`
- [ ] Check GitHub Actions runs (CI and Pages) on the Oni-Rush repo; the Actions run is the real proof for the `ONI_*` rename
- [ ] Open `https://hanssagita.github.io/Oni-Rush/` and confirm the tab title, then play one fight on desktop and phone
- [ ] GitHub → About: description, homepage link, topics; Settings → Pages: source "GitHub Actions"
- [ ] Update any external links to the old Pages address (it returns 404)
- [ ] Optional: rename the local folder after closing this session (copy the Claude memory folder for this project first)
