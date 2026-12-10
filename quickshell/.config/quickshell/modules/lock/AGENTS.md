# Session lock

## Purpose

Own the lock presentation and PAM-backed rendering lifecycle.

## Ownership

- `Lock.qml` tracks lock state and output reattachment. The shell and compositor supply session-wide lock and idle state.

## Local Contracts

- Keep the lock active across output loss, power cycling, and a Quickshell restart. Bind lock geometry to the active output’s logical dimensions.

## Work Guidance

- Use a nested session for password, failure, and output-loss verification with disposable credentials where applicable.

## Verification

- Verify failed authentication, successful unlock, and the panel geometry after output recovery.

## Child DOX Index
