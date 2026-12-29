# ADR 011: GitHub Actions CI/CD, GitHub Pages hosting, and lazy harness tool resolution
- Date: 2026-12-29
- Status: Accepted (names only: superseded in part by ADR 012)

## Context
The repository is public on GitHub (`hanssagita/Oni-Rush` (see ADR 012 for the rename)) and ships a single-threaded
Godot 4.8 web export (ADR 002) that needs no COOP/COEP headers. Previously there was no CI/CD,
no live hosting, no open-source community files, and `tools/loop/looplib/config.py` eagerly
required Godot, Blender, and Node on startup even for code-only checks.

## Decision
1. **Reuse `verify_gate.py` in CI** rather than duplicating test logic in shell scripts:
   - `.github/actions/setup-godot/action.yml` installs and caches Godot `4.8-stable` Linux x86_64
     and (when requested) extracts only `web_nothreads_release.zip`, `web_nothreads_debug.zip`,
     and `version.txt` from the official `.tpz` archive.
   - `.github/workflows/ci.yml` runs path-scoped jobs (`code-gate`, `asset-gate`, `web-build`
     → parallel `web-playtest` matrix across all 4 plans with `fail-fast: false`, `harness-gate`)
     aggregated into one stable `ci-status` check for branch protection.
   - Official `actions/*` releases only (`checkout@v7`, `cache@v6`, `setup-node@v7`,
     `setup-python@v7`, `configure-pages@v6`, `upload-pages-artifact@v5`, `deploy-pages@v5`,
     `upload-artifact@v7`, `download-artifact@v8`).
2. **GitHub Pages deployment** (`.github/workflows/deploy-pages.yml`):
   - Runs on pushes to `main` (ignoring docs/template-only edits) and manual `workflow_dispatch`.
   - Runs `--tier fast`, exports release `Web`, validates via `Gate.web_artifacts()`, removes
     stray `*.import` files from `build/web/`, adds `.nojekyll`, and deploys via `deploy-pages@v5`.
3. **Cross-platform, lazy tool resolution in `tools/loop/`**:
   - `config.load()` finds tools without failing eagerly; `Toolchain.require(tool)` raises
     `SetupError` (exit 2) only when a step actually needs that binary.
   - Added `ONI_WEB_CHANNEL` (so Linux CI runs Playwright with `chromium` while Windows defaults
     to `msedge`) and `ONI_PYTHON_VENV` + `.venv/bin/python` + `PIL`-on-`sys.executable` fallback.
4. **Explicitly set missing env overrides do not silently fall back to `PATH`**, ensuring tests
   and CI accurately surface misconfigured overrides.

## Alternatives rejected
- Committing `build/web/` to a `gh-pages` branch — bloats git history with 30+ MB wasm blobs.
- Third-party Godot/path-filter actions — extra supply-chain surface when a small composite
  action and `git diff --name-only` suffice.
- Separate bash CI scripts — drifts from local `verify_gate.py` checks.

## Consequences
- Contributors without Blender or Node can run `--tier fast` and `--tier code` locally.
- GitHub Pages must be configured once in repository Settings → Pages → Source: `GitHub Actions`.
- All harness edits remain verified by `--tier harness` negative fixtures.

## Affected files / modules
- `tools/loop/looplib/config.py`, `tools/loop/looplib/gates.py`, `tools/loop/verify_gate.py`
- `.github/actions/setup-godot/action.yml`, `.github/workflows/ci.yml`, `.github/workflows/deploy-pages.yml`, `.github/dependabot.yml`
- `README.md`, `LICENSE`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `SECURITY.md`
