# Plan: Oni Rush rebrand (remove every "Captain Commando" trace, GitHub Pages included)

## Summary
The game is **Oni Rush**, and the GitHub repo is now `hanssagita/Oni-Rush`. The code, docs, CI and the live
page still say "Captain Commando" / `Captain-Commando` (browser tab title, Godot project name, README badges,
issue-template links, clone URLs, loop skills, agents, package name) and still use `CC_*` / `__cc_*` / `cc-*`
identifiers (CC = Captain Commando). This plan renames all of it in small, gated loops, adds a **branding scan**
so the old name cannot come back, and ends with a checklist for the GitHub settings only the owner can change.

## User Story
As the owner of Oni Rush, I want the repo, the live page and the docs to carry only the Oni Rush name, so that
the project reads as its own original game and nothing points at another game's name.

## Problem → Solution
Live page `<title>Captain Commando</title>` (verified) at a Pages URL that moved to
`https://hanssagita.github.io/Oni-Rush/` (verified 200; the old `/Captain-Commando/` URL returns 404) and ~20 tracked
files with the old name → one consistent Oni Rush identity, enforced by a gate step.

## Metadata
- **Complexity**: Medium (mostly text, but it touches the harness, CI, debug bridge and the project name)
- **Source PRD**: N/A
- **Estimated files**: ~40 tracked files, ~12 loops (most are tiny)

---

## Discovery: every place the old name lives (searched: tracked files, case-insensitive, `captain`, `commando`, `CC_`, `__cc`, `cc-`, binaries, git history, live page)

### A. Visible branding (player- or visitor-facing)
| # | File:line | Old | New |
|---|---|---|---|
| A1 | `project.godot:13` `config/name` | `Captain Commando` | `Oni Rush` (this is the **browser tab title** and the exported page `<title>`; `build/web/index.html:6` is generated from it) |
| A2 | `README.md:1,5,6,7,16,22,26,81,89,90,149` | title note, badges, live link, issue link, clone URL, tree root | `Oni Rush`, `hanssagita/Oni-Rush`, `hanssagita.github.io/Oni-Rush/`; delete the "naming & originality" note (line 16) or rewrite it without the old name |
| A3 | `CONTRIBUTING.md:1,13,48,49` | `Oni Rush (Captain-Commando)`, Pages link, clone URL, `cd Captain-Commando` | same renames |
| A4 | `.github/ISSUE_TEMPLATE/config.yml:4,7` | Pages URL, design-brief blob URL | `Oni-Rush` URLs |

### B. Project docs and agent instructions
| # | File:line | Notes |
|---|---|---|
| B1 | `AGENTS.md:3` | "Captain Commando ("Oni Rush"): ..." → "Oni Rush: ..." |
| B2 | `LOOP.md:1` | `# LOOP CONTRACT: Captain Commando` |
| B3 | `.ai-context/README.md:3` | "working on Captain Commando ("Oni Rush")" |
| B4 | `.ai-context/decisions/011-ci-cd-and-github-pages.md:6` | repo slug. **ADRs are append-only**: do not rewrite the body; add "Superseded in part by 012" and let ADR 012 record the new slug |
| B5 | `.claude/agents/{asset-evaluator,godot-reviewer,playtest-evaluator}.md:3` | `description:` frontmatter |
| B6 | `.claude/skills/{game-feature-flow,loop-engineering}/SKILL.md:3,6` | frontmatter description + H1 |
| B7 | `.claude/PRPs/plans/completed/godot-web-practice-game.plan.md` (20 hits, old absolute path `D:\code\Captain Commando`), `.../lantern-street-stage-slice.plan.md:382`, `.claude/PRPs/reports/lantern-street-stage-slice-report.md:9` | archived records. Decision below |

### C. Tooling names derived from the old name (CC = Captain Commando)
| # | Where | Old | New |
|---|---|---|---|
| C1 | `tools/loop/web/package.json:2`, `package-lock.json` (root `name`, `packages[""].name`) | `captain-commando-loop-web` | `oni-rush-loop-web` |
| C2 | env vars: `tools/loop/looplib/config.py:36,60,80-84`, `gates.py:103-107`, `toolchain.json:2`, `.github/actions/setup-godot/action.yml:83`, `.github/workflows/ci.yml:169,289,290,370`, `deploy-pages.yml:49,59`, `README.md:105,117`, `CONTRIBUTING.md:39-43,93`, `AGENTS.md:33`, `tools/loop/README.md:19`, ADR 005/011, `loop-harness.md:33` | `CC_GODOT`, `CC_BLENDER`, `CC_NODE`, `CC_WEB_CHANNEL`, `CC_PYTHON_VENV`, `CC_PLAYTEST_TIMEOUT_SCALE` | `ONI_GODOT`, `ONI_BLENDER`, `ONI_NODE`, `ONI_WEB_CHANNEL`, `ONI_PYTHON_VENV`, `ONI_PLAYTEST_TIMEOUT_SCALE` |
| C3 | debug state global: `scripts/debug/debug_bridge.gd:6,24,32,41`, `tools/loop/web/playtest.mjs:3,81,204`, `tools/loop/web/README.md:5`, ADR 006 | `window.__cc_state` | `window.__oni_state` |
| C4 | report schemas: `tools/loop/web/playtest.mjs` (`cc-web-playtest/1`), `blender/validate_asset.py:139` (`cc-asset-gate/1`), `tests/run_tests.gd:130` (`cc-godot-tests/1`) | `cc-*` | `oni-*` (grep for consumers of `schema` first; none expected) |

### D. Outside the repo (the owner does these; `gh` is not installed here so I cannot verify them)
Repo description, topics and homepage; Settings → Pages → Source = **GitHub Actions**; social preview image; local
`origin` URL still `git@github.com:hanssagita/Captain-Commando.git` (GitHub redirects it, but fix it); anyone holding the old
Pages link gets a 404 (project Pages URLs do **not** redirect on rename); optional local folder rename.

### Checked and clean
`export_presets.cfg`, `icon.svg` (no text), `assets/`, `blender/*.py` (except C4), GLBs, scenes, HUD strings, git commit
messages, `.agents/` + `skills-lock.json` (third-party, gitignored: `cc-blender-skill` is someone else's repo, leave it),
`build/` (generated; regenerates from A1).

---

## Decisions to confirm (defaults chosen, none blocks the work)
1. **Rename the `CC_*` / `__cc_*` / `cc-*` identifiers too?** Default **yes**: they are the old name in initials and
   "make sure not miss" argues for it. Cost: one atomic harness+CI change. No local `CC_*` env vars are set on this
   machine (checked), so nothing local breaks; CI sets them itself in the workflow files.
2. **Archived plans/reports** (B7): default **sanitize** (project name → Oni Rush, old absolute path → `<repo root>`,
   the sentence "not a copy of Captain Commando" → "not a copy of any existing game"). Alternative: leave history untouched
   and allow-list those files in the scan.
3. **`.github/` joins the LH action surface** (needed because CI/issue-template files are not in any loop's `paths`
   and the diff gate fails files outside the surface). Alternative: edit `.github/` by hand, outside the loop system.
4. **Local folder** `D:\code\Captain Commando`: renaming is optional and last (R11); the repo does not depend on it.

## NOT Building
- No change to gameplay, assets, art, HUD text or the stage.
- No rename of third-party skills or `.agents/`.
- No new domain, logo or title screen (a branded logo/icon is a separate art task).
- No history rewrite (commit messages are clean; force-pushing is never needed).
- No push, Pages setting or repo-setting change without the owner's explicit OK.

---

## Mandatory Reading
| Priority | File | Why |
|---|---|---|
| P0 | `AGENTS.md`, `LOOP.md` | loop rules, budgets, action surfaces (surface is **enforced** by `diff_budget` → `gates.py:159`) |
| P0 | `tools/loop/toolchain.json` | loop `paths`, `web.plans`, `feature_notes` |
| P0 | `.ai-context/decisions/011-ci-cd-and-github-pages.md`, `005`, `006` | what the names are used for |
| P1 | `tools/loop/looplib/config.py`, `gates.py`, `verify_gate.py` (`harness` tier self-tests) | where env vars and checks live; how to add a self-tested check |
| P1 | `.github/workflows/{ci,deploy-pages}.yml`, `.github/actions/setup-godot/action.yml` | env var producers |
| P2 | `scripts/debug/debug_bridge.gd`, `tools/loop/web/playtest.mjs` | the `__cc_state` producer and consumer |

## Patterns to Mirror
- **Gate step with a proof it can fail**: `verify_gate.py` `selftest` list (`rejected_plan(...)`, `plan_must_fail`): add a branding self-test the same way, writing its sample into the evidence dir, never into `tools/loop/fixtures/`.
- **Transitional rename across surfaces** (producer and consumer live in different loops): publish **both** names first, switch the consumer, then drop the old one, so every commit keeps the web gate green.
- **Notes**: every loop updates the mapped `.ai-context/features/*.md`; ADR 012 records the rename (ADRs are append-only).

---

## Files to Change
| File | Action | Ticket |
|---|---|---|
| `tools/loop/looplib/branding.py`, `verify_gate.py`, `toolchain.json` (`branding` block, `.github/` surface, `brand` tier) | CREATE/UPDATE | R1 |
| `tools/loop/looplib/{config,gates}.py`, `toolchain.json` comment, `tools/loop/README.md`, `.github/**`, `AGENTS.md:33`, `CONTRIBUTING.md`, `README.md` | UPDATE | R2 |
| `scripts/debug/debug_bridge.gd` (+ its test) | UPDATE | R3a, R3c |
| `tools/loop/web/playtest.mjs`, `tools/loop/web/README.md` | UPDATE | R3b, R2 |
| `blender/validate_asset.py` | UPDATE | R4 |
| `tests/run_tests.gd` | UPDATE | R2 |
| `project.godot` (+ `tests/unit/test_main_scene.gd`) | UPDATE | R5 |
| `tools/loop/web/package.json`, `package-lock.json`, `.github/ISSUE_TEMPLATE/config.yml` | UPDATE | R6 |
| `.claude/agents/*.md`, `.claude/skills/*/SKILL.md`, `AGENTS.md`, `LOOP.md`, `.ai-context/README.md`, ADR 005/006/011 (superseded notes), **ADR 012 (CREATE)** | UPDATE/CREATE | R7 |
| `README.md`, `CONTRIBUTING.md` | UPDATE | R8 |
| `.claude/PRPs/**` archives | UPDATE | R9 |

---

## Step-by-Step Tasks (each is one `run_loop.py` loop; red first; budget limits apply)

### R1 — LH: branding scan (the meter for every later ticket) + `.github/` in the LH surface
- **ACTION**: add `tools/loop/looplib/branding.py` (`scan(root, patterns, allow) -> list[(path, line, text)]` over `git ls-files`, text files only) and a `--tier brand` gate step `branding_scan`. `toolchain.json` gets `"branding": {"forbidden": [...], "allow": [...]}` and `.github/` is added to the LH `paths` (update `AGENTS.md` repo map: LH owns `.github/`).
- **Forbidden patterns** (regex, case-insensitive): `captain[ _-]?comm?ando` (catches the typo "comando"), `\bCC_(GODOT|BLENDER|NODE|WEB_CHANNEL|PYTHON_VENV|PLAYTEST_TIMEOUT_SCALE)\b`, `__cc_state`, `\bcc-(web-playtest|asset-gate|godot-tests)\b`.
- **Allow list**: `.ai-context/decisions/012-*.md` and `.claude/PRPs/**/oni-rush-rebrand*` (they must name the old name to record the rename). Nothing else.
- **RED**: `verify_gate --tier brand` fails and prints ~40 hits (this list is the burn-down).
- **Self-test** (harness tier): write a temp file containing the old name into the evidence dir, run `scan` on that dir, expect a hit; also expect a clean dir to pass. Never touch `tools/loop/fixtures/`.
- **GOTCHA**: the scanner must not match `skills-lock.json` / `.agents/` (untracked, so `git ls-files` already excludes them), and must skip binaries (`.glb`, `.png`, `.import`, `.pck`, `.blend`).
- **VALIDATE**: `verify_gate --tier harness` PASS (self-test proves red + green); `--tier brand` is **red on purpose** until R9; `run_loop finish` must not require brand to be green yet (the loop tier is `harness`).

### R2 — LH: rename env vars, schema strings in harness, CI (atomic)
- **ACTION**: `CC_*` → `ONI_*` in `config.py`, `gates.py`, `toolchain.json` comment, `tools/loop/README.md`, `.github/actions/setup-godot/action.yml`, `.github/workflows/ci.yml`, `deploy-pages.yml`, `AGENTS.md`, `CONTRIBUTING.md`, `README.md`; `cc-web-playtest/1` → `oni-web-playtest/1` (`playtest.mjs`), `cc-godot-tests/1` → `oni-godot-tests/1` (`tests/run_tests.gd`).
- **Atomic because** the workflows set the variables and `config.py` reads them. No fallback to the old names (a clean break; `CC_*` is documented only in this repo).
- **Red first**: `--tier brand` hit count for C2/C4 harness rows is the red; add a `config.py` unit-style self-check: `ONI_GODOT=<path>` is honoured (run `python -c` in the self-test, or a tiny `tests/` python check) and `CC_GODOT` is **ignored**.
- **GOTCHA**: `grep -rn "schema"` for readers of the report schemas before renaming; `.github/**` YAML cannot be run locally: validate with `python -c "import yaml,sys; yaml.safe_load(open(f))"` for each file, and re-read the diff for every `env:`/`$GITHUB_ENV` line. The real proof is CI after R10.
- **VALIDATE**: `verify_gate --tier harness` + `--tier full` PASS locally; reviewer: godot-reviewer.

### R3 — transitional rename of `window.__cc_state` (three loops so the web gate stays green)
- **R3a (L1)**: `debug_bridge.gd` publishes **both** `window.__oni_state` and `window.__cc_state`. Red: unit test that the snapshot publish code string contains `__oni_state` (or extract the publish to a testable function).
- **R3b (LH)**: `playtest.mjs` (+ README) read `window.__oni_state`. Validate with `--tier web` (all 4 plans).
- **R3c (L1)**: remove `window.__cc_state` from `debug_bridge.gd`. Validate `--tier web`.
- **GOTCHA**: web verification takes ~190 s: run it in the background, never overlap gate runs.

### R4 — L2: `blender/validate_asset.py` schema `cc-asset-gate/1` → `oni-asset-gate/1`
- **VALIDATE**: `verify_gate --tier asset`; asset-evaluator is not needed (no model change) but the loop still needs a reviewer: godot-reviewer.

### R5 — L3: the project name (this is what changes the live tab title)
- **RED**: add to `tests/unit/test_main_scene.gd` an assertion `ProjectSettings.get_setting("application/config/name") == "Oni Rush"`. The exported `<title>` is derived from this setting, so the unit test is the automated guard; the `<title>` grep under VALIDATE is the evidence check.
- **ACTION**: `project.godot` `config/name="Oni Rush"`. `project.godot` is in the L3 surface but the unit test lives under `tests/` (L4 surface), so run this as an **L4** loop.
- **VALIDATE**: `verify_gate --tier full`; then `grep -o "<title>[^<]*" build/web/index.html build/web-debug/index.html` → both `Oni Rush`; playtest-evaluator confirms the captures are unchanged.
- **GOTCHA**: `config/name` also names the `user://` folder (`AppData/Roaming/Godot/app_userdata/<name>`); the game stores nothing there today. `.godot/` is a local cache that regenerates.

### R6 — LH: package name + issue-template links
- `package.json` + `package-lock.json` (root `name` and `packages[""].name`) → `oni-rush-loop-web`; `.github/ISSUE_TEMPLATE/config.yml` → `hanssagita/Oni-Rush` and `hanssagita.github.io/Oni-Rush/`.
- **VALIDATE**: `cd tools/loop/web && npm ci --dry-run` (lockfile still consistent), `verify_gate --tier harness`, `--tier web`.

### R7 — LH: agent/skill descriptions, loop docs, ADRs
- `.claude/agents/*.md`, `.claude/skills/*/SKILL.md` (descriptions say "Oni Rush"; keep trigger words intact), `AGENTS.md:3`, `LOOP.md:1`, `.ai-context/README.md:3`.
- **ADR 012 "Project name is Oni Rush"** (new, allow-listed): records the repo rename, the Pages URL change, the Godot `config/name`, `ONI_*`, `__oni_state`, `oni-*` schemas, that the old Pages URL is dead, and why history was not rewritten. Add one line "Superseded in part by 012 (names only)" to ADR 005, 006 and 011; update `decisions/README.md`; update `loop-harness.md` / `web-export.md` notes.
- **VALIDATE**: `verify_gate --tier harness`; godot-reviewer fact-checks the docs against the code (as in T19).

### R8 — docs (no diff budget, still a loop for the reviewer): `README.md`, `CONTRIBUTING.md`
- Title `# Oni Rush`; badges, live link, issue link, clone URL (`https://github.com/hanssagita/Oni-Rush.git`, `cd Oni-Rush`), repo tree root `Oni-Rush/`; delete or rewrite the naming note (line 16) so it only states originality ("all characters ... are original, inspired by public Japanese folklore").
- Keep the CI/Pages badge URLs consistent with the workflow file names (`ci.yml`, `deploy-pages.yml` do not change).

### R9 — archives sanitized, then **brand scan goes green and is wired in**
- Apply Decision 2 to `.claude/PRPs/**`.
- **Wire the scan in**: add `branding_scan` to the `fast`, `code` and `full` tiers (LH) so every future loop is guarded; update `AGENTS.md` command table and `loop-harness.md`.
- **VALIDATE**: `verify_gate --tier brand` → 0 hits (only the allow-listed ADR 012 and this plan); `--tier harness` (self-test still proves it fails); `--tier full`.

### R10 — publish and verify live (needs the owner's explicit OK to push)
1. `git remote set-url origin git@github.com:hanssagita/Oni-Rush.git` (local config only).
2. Ask the owner: "push `main` to origin?" Then push. CI (`ci.yml`) and `deploy-pages.yml` run.
3. Verify without `gh`: `curl -s https://api.github.com/repos/hanssagita/Oni-Rush/actions/runs?per_page=5` (public repo, unauthenticated) → latest runs `conclusion: success`; `curl -s https://hanssagita.github.io/Oni-Rush/ | grep -o "<title>[^<]*"` → `Oni Rush`; open the page and play the first fight on desktop and a phone.
4. If CI fails because of the `ONI_*` rename, fix forward in a new loop (the workflows cannot be run locally).

### R11 — owner checklist (outside the repo) and optional folder rename
- [ ] GitHub → repo **About**: description "Oni Rush: original Japanese-fantasy 3D lane brawler (Godot 4.8, web)", homepage `https://hanssagita.github.io/Oni-Rush/`, topics (`godot`, `beat-em-up`, `web-game`, `gdscript`).
- [ ] Settings → Pages → Source is **GitHub Actions**; Settings → General confirms the name `Oni-Rush`.
- [ ] Social preview image (Settings → General) if you have one.
- [ ] Update external links to the old Pages URL (bookmarks, socials, itch pages): it returns 404.
- [ ] Optional: rename the local folder `D:\code\Captain Commando` → `D:\code\Oni Rush` **after** closing this session. Claude's per-project memory is keyed by the folder path (`C:\Users\hans\.claude\projects\D--code-Captain-Commando`): copy that folder to `...\D--code-Oni-Rush` first or the memory/history will not follow. Nothing in the repo depends on the folder name.

---

## Testing Strategy

| Test | Expected | Ticket |
|---|---|---|
| branding scan red→green | `--tier brand` hit list shrinks to 0 | R1→R9 |
| scan self-test | sample with the old name is caught; clean sample passes | R1 |
| `ONI_GODOT` honoured, `CC_GODOT` ignored | tool resolution | R2 |
| `application/config/name == "Oni Rush"` | unit test | R5 |
| `__oni_state` published, playtests still pass | `--tier web`, 4 plans | R3 |
| exported `<title>` | `Oni Rush` in `build/web*/index.html` | R5 |
| lockfile consistent | `npm ci --dry-run` | R6 |
| CI + Pages after push | runs `success`, live `<title>` | R10 |

Edge cases: typo variant "Captain Comando" (regex `comm?ando`); `Captain-Commando` and `captain_commando` (regex separators);
the old name inside a URL; the allow-list must be narrow (a wildcard that hides a real leftover defeats the point);
the scan must not read gitignored third-party files; Windows line endings (`.gitattributes`/CRLF warnings are harmless).

## Validation Commands
```bash
python tools/loop/verify_gate.py --tier fast        # after each edit
python tools/loop/verify_gate.py --tier brand       # burn-down meter, 0 hits at the end
python tools/loop/run_loop.py verify                # per loop
python tools/loop/verify_gate.py --tier harness     # proves every checker (incl. branding) can fail
python tools/loop/verify_gate.py --tier full        # ~190 s, run in the background
git grep -n -i -E "captain[ _-]?comm?ando|CC_(GODOT|BLENDER|NODE|WEB_CHANNEL|PYTHON_VENV|PLAYTEST)|__cc_state|cc-(web|asset|godot)" -- . ':!.ai-context/decisions/012*' ':!.claude/PRPs/plans/oni-rush-rebrand.plan.md'
curl -s https://hanssagita.github.io/Oni-Rush/ | grep -o "<title>[^<]*"
```

## Acceptance Criteria
- [ ] `git grep` above returns nothing; `verify_gate --tier brand` PASS and wired into `fast`/`code`/`full`
- [ ] `project.godot` name is `Oni Rush`; exported pages show `<title>Oni Rush</title>`
- [ ] README, CONTRIBUTING, issue templates, badges and clone URLs use `hanssagita/Oni-Rush` and the new Pages URL
- [ ] `ONI_*` env vars, `window.__oni_state`, `oni-*` schemas everywhere; no old names left
- [ ] ADR 012 written; ADR 005/006/011 marked superseded in part; notes updated
- [ ] local `origin` points to `Oni-Rush.git`; after the approved push CI is green and the live page loads and plays
- [ ] owner checklist R11 handed over; gameplay untouched (same 100+ unit tests, same 4 playtests)

## Risks
| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| CI breaks after the env var rename (workflows cannot run locally) | Medium | Medium (red CI, Pages not redeployed, old page stays up) | R2 is atomic; YAML parse check + diff re-read; verify via the Actions API after push; fix forward |
| A loop fails the diff gate for files outside the surface (`.github/`) | High if unplanned | Low | R1 adds `.github/` to LH first (Decision 3) |
| Web gate goes red mid-rename of `__cc_state` | Medium | Low | transitional three-step rename (R3a/b/c) |
| Over-broad allow-list hides a real leftover | Low | Medium | allow only ADR 012 and this plan; reviewer checks the allow list |
| Old Pages URL 404 breaks links shared earlier | Certain | Low | owner checklist; cannot be redirected on project Pages |
| Folder rename loses Claude memory/history | Medium | Low | optional, last, copy the memory folder first |

## Notes
- The repo remote already redirects (`Captain-Commando` → `Oni-Rush`), so nothing breaks while the local URL is stale.
- Verified now: live page title is still "Captain Commando"; new Pages URL is up (200); old Pages URL is 404; local `main` equals `origin/main` (`c88f5e0`, the CI/CD commit is already in).
- `gh` is not installed on this machine, so repo settings (About, Pages source) cannot be read or changed from here.
