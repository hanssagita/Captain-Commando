## Summary
<!-- Briefly explain what this PR changes and why. -->

## Linked Issue
<!-- e.g., Closes #12 -->

## Type of Change
- [ ] Gameplay / GDScript / Scenes (`scripts/`, `scenes/`)
- [ ] 3D Assets / Blender / Specs (`blender/`, `assets/`)
- [ ] UI / HUD / Mobile Touch Controls
- [ ] Web Export / CI / Tooling (`.github/`, `export_presets.cfg`, `tools/loop/`)
- [ ] Documentation / Community Files

## Local Verification
<!-- Check every gate tier you ran locally and paste the summary line if helpful. -->
- [ ] `python3 tools/loop/verify_gate.py --tier fast`
- [ ] `python3 tools/loop/verify_gate.py --tier code`
- [ ] `python3 tools/loop/verify_gate.py --tier asset` *(if touching `blender/` or `assets/`)*
- [ ] `python3 tools/loop/verify_gate.py --tier web` *(if touching export/gameplay/UI/assets)*
- [ ] `python3 tools/loop/verify_gate.py --tier harness` *(if touching `tools/loop/` or test runner)*

## Screenshots / Preview Evidence
<!-- Required for visual, UI, shader, or 3D character changes (attach screenshots or Blender contact sheets). -->

## Checklist
- [ ] All code, names, models, audio, and levels are **original work** (or properly licensed CC0 / MIT-compatible with attribution noted above).
- [ ] Did not edit `tools/loop/fixtures/` or weaken existing tests, budgets, or playtest plans to force a PASS.
- [ ] Updated relevant `.ai-context/features/*.md` or docs if behavior changed.
- [ ] No generated directories committed (`build/`, `.godot/`, `.loop/`, `node_modules/`).
