# ADR 002: Single-threaded web export, no COOP/COEP
- Date: 2026-12-29
- Status: Accepted

## Context
Threaded web builds need `SharedArrayBuffer`, which needs Cross-Origin-Opener/Embedder-Policy
headers. itch.io, GitHub Pages and plain static hosts do not all allow setting them.

## Decision
Web preset uses `variant/thread_support=false` and `extensions_support=false`. Any static host works.

## Alternatives rejected
- Threaded build — better audio latency, but breaks on hosts without COOP/COEP.

## Consequences
- The web gate fails if `index.worker.js` appears in the export (`web_artifacts` step).
- No GDExtension on web.

## Affected files / modules
- `export_presets.cfg` — Web preset options
- `tools/loop/looplib/gates.py` — `web_artifacts`
