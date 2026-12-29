# ADR 001: Compatibility renderer everywhere
- Date: 2026-12-29
- Status: Accepted

## Context
The game ships to desktop and mobile browsers. Godot 4.8's Web export only supports the
Compatibility (OpenGL ES 3 / WebGL 2) renderer.

## Decision
`rendering_method` and `rendering_method.mobile` are both `gl_compatibility`, so desktop runs
show the same rendering as the web build.

## Alternatives rejected
- Forward+ on desktop, Compatibility on web — two looks to test; shaders and lights would drift.

## Consequences
- No SDFGI, volumetric fog, compute shaders or Forward+-only features. Check `godot-shaders`
  notes for Compatibility limits before writing shaders (outline shader in M4).
- Headless browser tests render through SwiftShader WebGL 2 (see ADR 005).

## Affected files / modules
- `project.godot` — `[rendering]` section
