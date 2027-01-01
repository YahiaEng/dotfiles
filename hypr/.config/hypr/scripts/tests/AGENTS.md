# Desktop regression suites

## Purpose

Check desktop shortcuts, geometry, configuration, and service behavior.

## Ownership

- `quickshell-fixtures/compliant-bar-qml-root/` mirrors the registered layer namespaces and reservation permissions. Keep separate windows in the same fixture when they share a source file.

- `atlas-rail-test.mjs` checks compact and full output sizes, frame ordering, workspace counts, battery visibility, menu placement with and without a reservation, hover targets and interrupted drawer motion.
- `atlas-shortcuts.py` drives shortcut checks and `atlas-session-layout.py` checks companion compositor profiles. The geometry tests exercise both bar paths.
- `atlas-web-app-test.py` checks saved website names, URLs, persistence and protection of malformed registries.
- `atlas-comfy-models-test.py` checks model publication and credential handling with offline fixtures.

## Local Contracts

- Keep fixtures and services isolated. Capture output from the test session to distinguish it from the operator’s desktop.

## Work Guidance

- Add or adjust fixtures when an existing regression gate needs to exercise a changed contract.

## Verification

- Run the matching suite from the repository root. Self-test changed lint or diagnostic scripts if they provide that mode.

## Child DOX Index
