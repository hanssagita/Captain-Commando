# ADR 008: Debug-only `?stage_start=N` skip
- Date: 2026-12-29
- Status: Accepted

## Context
Browser playtests run at ~3-5 fps headless. Walking the whole 54 m stage and clearing three fights would
take minutes and cannot be scripted (plans have no conditional logic), yet the end of the stage (gate, banner,
end wall) and the retry flow must be proven in the browser.

## Decision
`StageManager` reads `?stage_start=N` (1-based) from the page URL and calls `skip_to(N - 1)`: the hero stands
3 m before encounter N, or in front of the gate when N is past the last encounter. The read is guarded by
`OS.has_feature("web") and OS.is_debug_build()`, so the **release export ignores it**. The value is parsed by
`StageManager.parse_stage_start` (at most 3 digits; anything else is 0 = no skip). Web plans set it with the
plan-level `query` field (letters, digits, `_ = &` only; harness setup error otherwise).

## Alternatives rejected
- A cheat key or in-game menu: ships to players.
- Teleporting from the playtest runner: the game, not the harness, owns hero and camera limits.
- Always-on parameter: lets players skip the stage in the release build.

## Consequences
- Any new stage state a skip must respect (limits, phase, HUD) has to be set inside `skip_to`; its unit tests guard this.
- `stage_end.json` and `stage_fight.json` depend on it.

## Affected files / modules
- `scripts/stage_manager.gd`, `tests/unit/test_stage_manager.gd`, `tools/loop/web/playtest.mjs` (`query`),
  `tools/loop/web/plans/stage_end.json`, `stage_fight.json`
