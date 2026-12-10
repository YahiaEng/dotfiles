# UWSM session integration

## Purpose

Own the shared environment and per-compositor user service wiring.

## Ownership

- `.config/uwsm/` owns environment scripts consumed by the installed session entry points.

## Local Contracts

- Keep per-session compositor variables scoped to that session. Shared graphical apps launch through `app-launch` and survive a Quickshell restart.

## Work Guidance

- Verify login and clean session teardown when changing environment or service ordering.

## Verification

- Use `hypr/.config/hypr/scripts/tests/atlas-session-layout.py` for native profile integration.

## Child DOX Index
