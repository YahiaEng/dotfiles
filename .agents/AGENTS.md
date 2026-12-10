# Agent skills

## Purpose

Make the project’s reusable design, testing, and tooling skills available from the checkout.

## Ownership

- `skills/` holds the project copies and their bundled resources. `SOURCES.md` records upstream revisions, local edits, licenses, and plugin dependencies.
- The root `AGENTS.md` owns project-wide operating rules. Skills supply methods for the task at hand.

## Local Contracts

- Keep one canonical copy of each skill. `.claude/skills` links to `skills/` for Claude Code discovery.
- Keep upstream licenses, required resources, and valid relative paths. Exclude installed dependencies, session logs, credentials, and plugin caches.

## Work Guidance

- Use UI/UX Pro Max for interface design, the relevant QA skill for the review, and Playwright for browser flows. Use the owning DOX contract for native desktop entry points and live capture requirements.
- Resolve examples that point to a user skill install from this checkout instead. For Playwright use `$(git rev-parse --show-toplevel)/.agents/skills/playwright/scripts/playwright_cli.sh`.
- When updating a skill, import a specific upstream revision and record the change in `SOURCES.md`.

## Verification

- Check that each skill has a `SKILL.md`, its referenced resources resolve, and the Claude skill link stays inside the checkout. Smoke-test any local executable affected by a path adjustment.

## Child DOX Index
