---
name: game-feature-flow
description: End-to-end AI development flow for a Captain Commando feature or milestone (e.g. M2b Asahi rig + animations, M3 Oni AI, M4 outline shader/stage): intake → spec with objective acceptance criteria → human spec approval → ordered loop tickets (L2 asset, L1 gameplay, L4 integration, L3 web) each run with loop-engineering → reviewers → human acceptance → context promotion. Use for /game-feature-flow, "implement milestone", "build feature X", or any request that spans code + art + web.
---

# Game feature flow (Captain Commando)

Graph: `LOOP.md` §1. One feature = one spec = several bounded loops. Each loop is small enough to verify.

## Stage 1: Intake (read-only)
1. Read `docs/design-brief.md` (milestones, pitch, visual direction), `.ai-context/README.md`,
   `.ai-context/skill-map.md`, and all feature notes + ADRs the feature will touch.
2. Run `python tools/loop/verify_gate.py --tier full`. If it is not green, stop: report or fix the baseline
   first (separate loop). Never build on a red baseline.
3. Load the domain skills from the skill map (e.g. M2b: `blender-animation`, `animation-quality-gate`,
   `blender-export`, `godot-animation`, `game-feel`).

## Stage 2: Spec → HUMAN GATE
1. Copy `docs/features/_TEMPLATE.md` to `docs/features/<slug>.md` and fill it in.
2. Every acceptance criterion maps to ONE objective check: a unit test name, an asset spec field, or a
   playtest plan step. Subjective criteria (look, feel) map to an evaluator score ≥ 7 **plus** human approval.
   If a criterion can't be checked, rewrite it until it can, or mark it "human-only" explicitly.
3. Split the work into loop tickets that each fit their loop's diff budget and action surface
   (`LOOP.md` §2). Typical order: L2 asset → L1 gameplay → L4 integration → L3 web. Independent tickets
   may swap order. Name the reviewer and any human gate per ticket.
4. Ask the human to approve the spec (show the AC table and tickets). **Do not start loops before approval.**
   Set `Status: approved` once they agree.

## Stage 3: Execute tickets
For each ticket in order: run the `loop-engineering` skill with the ticket's loop type and goal.
- After each finished loop, tick the ticket in the spec and note the evidence path.
- A loop that STOPs → pause the flow, report to the human with the escalation details, and adjust the spec
  together (split the ticket, change the approach). Never silently skip a ticket.
- L2 art milestones: show the human the contact sheet + asset-evaluator verdict and wait for approval
  before tickets that depend on that asset.
- Work outside a ticket's action surface = new ticket, not a wider loop.

## Stage 4: Acceptance → HUMAN GATE
1. `python tools/loop/verify_gate.py --tier full` must PASS.
2. `playtest-evaluator` over the latest web evidence with the spec's AC list; every AC covered
   (`missing_coverage` empty) and score ≥ 7.
3. Present to the human: AC table with each check's result + evidence paths, screenshots, evaluator
   scores, open defects (medium/low), what to try on a real phone. Ask for acceptance.

## Stage 5: Close out
- Spec `Status: done`; `docs/design-brief.md` milestone table updated.
- Feature notes and ADRs are complete (loops promote as they go; check for cross-feature gotchas now).
- Nothing pushed, deployed or published without explicit human approval.
