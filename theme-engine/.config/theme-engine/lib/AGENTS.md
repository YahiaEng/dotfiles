# Theme generation and publication

## Purpose

Own the render pipeline, publication transaction, and application-specific adapters.

## Ownership

- `generate.sh` stages templates and appearance inputs. `publication.py` owns journal recovery and atomic publication. Terminal, font, motion, and application adapters own their rendered files.

## Local Contracts

- Stage and inspect isolated template changes before deploying a generated file. Preserve saved mode, user-owned files, and rollback behavior across interrupted or concurrent applications.
- Use the resolved terminal palette and selected typography for Kitty, Foot, and Starship. Keep the Paper and Ink color and opacity rules in the shared pipeline.

## Work Guidance

- Exercise partial and full renders when changing shared outputs. Verify the consumers that actually read the changed file.

## Verification

- Run `verify/theme-publication-test.sh` and `theme-parity`.

## Child DOX Index
