# ADR 006: DebugBridge state protocol for playtests and agents
- Date: 2026-12-29
- Status: Accepted (names only: superseded in part by ADR 012)

## Context
Browser playtests and evaluator agents need the game's state; pixels alone cannot prove that a
hit landed. The canvas exposes no DOM.

## Decision
Autoload `DebugBridge` (`scripts/debug/debug_bridge.gd`) gathers `get_debug_state()` from every
node in group `debug_state`, keyed by node name, plus `frame`, `fps`, `time_scale`, `ready`. In
**debug web builds only** it publishes `window.__oni_state` (nested) and
`window.render_game_to_text()` (flat `"Hero.x"` keys, compatible with the web-game-playtest skill)
every 6 frames. Release and desktop builds publish nothing.

## Alternatives rejected
- Reading state through `JavaScriptBridge.create_callback` return values — not reliable across
  4.x; pushing a JS global is simple.
- Pixel-only assertions — cannot tell damage from animation.

## Consequences
- New gameplay entities that tests or agents must observe: `add_to_group(&"debug_state")` in
  `_ready()` and implement a read-only `get_debug_state() -> Dictionary` of plain values.
- Provider methods must never change game state.
- The web gate playtests the **debug** export (`build/web-debug`); the release export is checked
  for artifacts only.

## Affected files / modules
- `scripts/debug/debug_bridge.gd`, `project.godot` `[autoload]`, `scripts/hero.gd`,
  `scripts/training_dummy.gd`, `tools/loop/web/playtest.mjs`
