# Reproduction and integration checks

## Purpose

Provide isolated gates for installing, stowing, and exercising the desktop.

## Ownership

- `container-run.sh` scaffolds verification. `theme-publication-test.sh`, `appearance-live-test.sh`, and `bar-visibility-test.sh` cover shared theme and shell behavior.

## Local Contracts

- Keep verification state disposable and record which hardware, environment, and application entry point were tested.

## Work Guidance

- Use the VM guide in `VERIFICATION.md` for scenarios that require a fresh Arch boot or privileged changes.

## Verification

- Run the matching shell or Python checks from the checkout and verify the documented entry point.

## Child DOX Index
