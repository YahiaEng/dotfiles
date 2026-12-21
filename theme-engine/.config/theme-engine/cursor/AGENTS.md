# Atlas cursor artwork

## Purpose

Own shared cursor artwork and its renderer inputs.

## Ownership

- The style definitions and artwork here feed Atlas cursor rendering and Settings previews. Pinned compositor builds live in `system/atlas-cursor/`.

## Local Contracts

- Use a black arrow with a light edge, white hand and multicolor busy wheel for macOS. Keep directional tilt and the shared pointer hotspots.
- Keep named cursor states, hotspots, scales, and appearance preferences consistent between the artwork and compositor renderers.

## Work Guidance

- Inspect changed cursors at the live pointer and in Settings → Input → Cursor.

## Verification

- Use `system/atlas-cursor/tests/check-formats` and verify changed named states on the affected sessions.

## Child DOX Index
