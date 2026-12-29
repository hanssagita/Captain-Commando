# Feature spec: Lantern Street (first stage slice)
- Slug: lantern-street
- Milestone: M3 (enemy AI) + M4 (first stage slice), see docs/design-brief.md
- Status: done in code; **awaiting human art approval and a desktop + phone play test**
- Owner (human approver): project owner

## Player-facing goal
Walk right down a lantern-lit street, beat three locked fights against four kinds of oni and yokai, then reach
a torii gate. Walking right after the last fight shows "STAGE 1 - STILL IN DEVELOPMENT - more coming soon" and
the hero cannot go further. Dying offers a retry.

## Acceptance criteria
| # | Criterion | Check | Loop | Result |
|---|---|---|---|---|
| AC1 | 3 new monsters with distinct silhouettes | `assets/specs/enemy_oni_blue.json`, `enemy_karakasa.json`, `enemy_kappa.json`; asset-evaluator (Blue Oni 7, Karakasa 7, Kappa 7); human art OK | L2 | gate green; **human art approval pending** |
| AC2 | Enemies approach, telegraph, attack, get hurt, get knocked down, die | `test_enemy_ai.gd` (walk, windup cancel, hit/launch/KO, knockdown wake) | L1 | pass |
| AC3 | At most 2 enemies attack at once | `test_enemy_ai.gd::test_at_most_two_enemies_attack_at_once`, `test_held_back_enemies_get_a_turn`, slot-release tests | L1 | pass |
| AC4 | Hero has HP, takes damage, dies, can retry | `test_hero_health.gd`, `test_stage_manager.gd::test_retry_waits_then_reloads_and_resets_time_scale`, `stage_fight.json` | L1/L3 | pass |
| AC5 | Camera and hero lock until the encounter is cleared; GO prompt | `test_camera_lock.gd`, `test_stage_manager.gd`, `test_hud.gd`; `stage_end.json` shows GO >> | L1/L3 | pass (GO after a real clear is unit-tested; no plan can win a fight blind) |
| AC6 | Three encounters spawn the roster off-screen per layout | `test_stage_manager.gd::test_enemies_spawn_off_screen_with_unique_names`, `stage_fight.json` (first lock) | L1/L3 | pass |
| AC7 | After the last fight "STILL IN DEVELOPMENT" shows and the hero cannot pass x = 57 | `test_stage_manager.gd::test_end_banner_says_still_in_development`, `test_stage_dressing.gd` (sign hidden until `stage_ended`), `stage_end.json` | L1/L3 | pass |
| AC8 | HUD readable, controls not obstructed | `test_hud.gd`, `test_arena_framing.gd`, playtest-evaluator 9 | L1/L3 | pass with open items (below) |
| AC9 | Web build inside size/perf gates; <= 16 mesh objects per new character (spec budget; actual 10-13) | `verify_gate --tier web` (pck 0.85 MB of 25), spec budgets | L2/L3 | pass |
| AC10 | Original content only | no names, art, music or levels from other games in the repo | human | **human review pending** |

## Out of scope
Rigged enemy animation (M3), bosses, pickups, a second stage, audio, a title screen, score, lives, co-op.

## Loop tickets (as executed)
T1 camera limits, T2 hero HP/death, T3 enemy base and stats, T4 enemy AI + attack slots, T5 knockdown, T6-T9 asset
pipeline + 3 new monsters (L2), T10 enemy scenes, T11 StageManager (split a/b/c), T12 arena framing, T13 HUD (split a/b/c),
T14 main-scene integration and test migration (split a/b), T15 street dressing (a/b), T16 lanterns and gate, T17 stage plans
(+ two harness loops: plan `query`, `repeat` step), T18 register plans and note mappings, T19 promotion.

## Risks / open questions (carried to the human)
- Front lane (z = +3.5) is ~4 m from the camera; a fighter there can leave the screen. JUMP/HIT can sit over a fighter at the right arena edge.
- Enemy windup pose reads as a tell or as a knockdown: needs a headed look.
- Nothing cues the lock moment except the camera stopping.
- The END banner is ~1170 px wide; portrait or narrow phones are untested.
- A blind button-masher dies in encounter 1 (two Oni, 14 damage each). Tuning is a design call, not done here.

## Skills to load
See `.ai-context/skill-map.md`.
