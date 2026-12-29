# Feature spec: <name>
- Slug: <kebab-slug>
- Milestone: <M2b | M3 | ...> (see docs/design-brief.md)
- Status: draft | approved | in-progress | done
- Owner (human approver): <name>

## Player-facing goal
<1–3 sentences: what the player can do or see afterwards>

## Acceptance criteria (each must map to an objective check)
| # | Criterion | Check (test / spec / playtest step) | Loop |
|---|---|---|---|
| AC1 | <e.g. Asahi has idle, walk, punch_1..3, jump, hurt clips> | `assets/specs/hero_asahi.json` `required_animations` | L2 |
| AC2 | <e.g. walking plays "walk", standing plays "idle"> | `tests/unit/test_hero_anim.gd::test_walk_plays_walk` | L1/L4 |
| AC3 | <e.g. combo in browser shows punch poses> | `tools/loop/web/plans/<slug>.json` + playtest-evaluator ≥ 7 | L3 |
| AC4 | <subjective look> | asset-evaluator ≥ 7 + human approval | L2 |

## Out of scope
- <explicitly not in this feature>

## Loop tickets (executed in order; each is one `run_loop.py` loop)
| # | Loop | Goal (one sentence, testable) | Action surface | Depends on |
|---|---|---|---|---|
| T1 | L2 | <...> | `blender/`, `assets/` | — |
| T2 | L1 | <...> | `scripts/`, `tests/unit/` | — |
| T3 | L4 | <...> | `scenes/`, `scripts/` | T1, T2 |
| T4 | L3 | <...> | `tools/loop/web/plans/` | T3 |

## Risks / open questions
- <...>

## Skills to load
- <from .ai-context/skill-map.md>
