# DOX framework

- [DOX](https://github.com/agent0ai/dox) organizes this repository’s AGENTS.md hierarchy. [License](docs/licenses/dox.txt)
- Agent must follow DOX instructions across any edits

## Core Contract

- AGENTS.md files are binding work contracts for their subtrees
- Work products, source materials, instructions, records, assets, and durable docs must stay understandable from the nearest applicable AGENTS.md plus every parent AGENTS.md above it

## Read Before Editing

1. Read the root AGENTS.md
2. Identify every file or folder you expect to touch
3. Walk from the repository root to each target path
4. Read every AGENTS.md found along each route
5. If a parent AGENTS.md lists a child AGENTS.md whose scope contains the path, read that child and continue from there
6. Use the nearest AGENTS.md as the local contract and parent docs for repo-wide rules
7. If docs conflict, the closer doc controls local work details, but no child doc may weaken DOX

Do not rely on memory. Re-read the applicable DOX chain in the current session before editing.

## Update After Editing

Every meaningful change requires a DOX pass before the task is done.

Update the closest owning AGENTS.md when a change affects:

- purpose, scope, ownership, or responsibilities
- durable structure, contracts, workflows, or operating rules
- required inputs, outputs, permissions, constraints, side effects, or artifacts
- user preferences about behavior, communication, process, organization, or quality
- AGENTS.md creation, deletion, move, rename, or index contents

Update parent docs when parent-level structure, ownership, workflow, or child index changes. Update child docs when parent changes alter local rules. Remove stale or contradictory text immediately. Small edits that do not change behavior or contracts may leave docs unchanged, but the DOX pass still must happen.

## Hierarchy

- Root AGENTS.md is the DOX rail: project-wide instructions, global preferences, durable workflow rules, and the top-level Child DOX Index
- Child AGENTS.md files own domain-specific instructions and their own Child DOX Index
- Each parent explains what its direct children cover and what stays owned by the parent
- The closer a doc is to the work, the more specific and practical it must be

## Child Doc Shape

- Create a child AGENTS.md when a folder becomes a durable boundary with its own purpose, rules, responsibilities, workflow, materials, or quality standards
- Work Guidance must reflect the current standards of the project or user instructions; if there are no specific standards or instructions yet, leave it empty
- Verification must reflect an existing check; if no verification framework exists yet, leave it empty and update it when one exists

Default section order:
- Purpose
- Ownership
- Local Contracts
- Work Guidance
- Verification
- Child DOX Index

## Style

- Keep docs concise, current, and operational
- Document stable contracts, not diary entries
- Put broad rules in parent docs and concrete details in child docs
- Prefer direct bullets with explicit names
- Do not duplicate rules across many files unless each scope needs a local version
- Delete stale notes instead of explaining history
- Trim obvious statements, repeated rules, misplaced detail, and warnings for risks that no longer exist

## Closeout

1. Re-check changed paths against the DOX chain
2. Update nearest owning docs and any affected parents or children
3. Refresh every affected Child DOX Index
4. Remove stale or contradictory text
5. Run existing verification when relevant
6. Report any docs intentionally left unchanged and why

## Project workflow

- This checkout serves physical Arch and Arch WSL2 with Weaselway. Hyprland is the default session. Mango, Niri, and Umbriel are optional native sessions.
- Inspect `git status --short` first and preserve existing edits. Scope commits to the requested changes.
- `install.sh` and `stow.sh` own shared onboarding. Run `./install.sh --plan` to inspect platform selection without sudo. Edit configuration in its Stow package and keep generated and host-local state outside Git.
- Stow initializes the first Zen profile when Zen is installed and configures the Atlas notification hook for Codex. Existing Zen profiles and explicit Codex notification commands take precedence.
- Shared setup installs Kando in the user account. Stow seeds its editable Atlas pie menu. Keep the left Alt tap separate from the existing Super menu and modifier combinations.
- Full WSL setup installs the desktop session command, Codex clipboard adapter, RTKit, PipeWire buffer settings and user service scheduling rules. Keep these integrations out of native, core-only and gaming-only installs.
- Let the full system upgrade handle installed Quickshell builds to preserve newer local Qt rebuilds. Keep the D-Bus services directory user-owned so Luciole can publish its file manager service alongside the stowed notification service.
- Shared onboarding provides Python, uv, Zenity, and WebKitGTK for the AI tools. ComfyUI and its model weights install on demand under the user's data directory.
- Keep preset and wallpaper-derived theming on the shared pipeline. The theme engine stages and commits its output under `~/.local/state/theme/`.
- DOX owns active project instructions. The historical GSD records remain in `.planning/`. When a task is accepted, record the outcome, evidence, and open checks in the relevant verification record.
- At each completed task or milestone, update the relevant DOX and verification records, then commit and push the verified project changes.
- `.agents/skills/` is the canonical project skill library. `CLAUDE.md` imports this rail for Claude compatibility, and `.claude/` carries Claude-specific configuration and links to the shared skills.
- For smaller app packages outside the index, use this rail for Stow ownership and the theme engine’s contract for generated appearance.

## User Preferences

- Always include a working web preview when presenting designs, visual options, or UI changes.
- Use Skybearer in Prism Wing for Atlas. Favor Moonwell, Dreamveil and Prism Wing for soft, colorful fantasy gradients.
- Use the project copies of UI/UX Pro Max and the applicable QA skills for UI work. Follow the [Quickshell live review rules](quickshell/AGENTS.md) for desktop surfaces.
- Use regular shortcuts and UI entry points for acceptance. Include the tested compositor and display configuration when they affect the outcome.
- Preserve the established hardware input selection. Apply platform-specific and application-specific preferences in the owning child contract.

## Child DOX Index

The root owns installation and workflow decisions that span several packages. Each child owns its listed subtree.

- [`.agents/`](.agents/AGENTS.md) — Checked-in skills, source revisions, and plugin dependencies.
- [`.planning/`](.planning/AGENTS.md) — Planning history, milestone records, and open follow-ups.
- [`docs/`](docs/AGENTS.md) — Verification records, case studies, and their assets.
- [`fastfetch/`](fastfetch/AGENTS.md) — Text overview, logo artwork, and viewport-aware layout.
- [`fish/`](fish/AGENTS.md) — Interactive shell startup, integration, and the Starship base.
- [`foot/`](foot/AGENTS.md) — Default terminal configuration.
- [`hypr/`](hypr/AGENTS.md) — Hyprland Lua profile, shared desktop commands, and their tests.
- [`kando/`](kando/AGENTS.md) — Kando installation, Atlas pie menu, appearance adapter and user service.
- [`kitty/`](kitty/AGENTS.md) — Optional terminal configuration and Kitty-specific integrations.
- [`mango/`](mango/AGENTS.md) — Native Mango configuration and session wiring.
- [`matugen/`](matugen/AGENTS.md) — Templates for generated theme files.
- [`niri/`](niri/AGENTS.md) — Native Niri configuration and session wiring.
- [`quickshell/`](quickshell/AGENTS.md) — Atlas Shell surfaces, shared UI, and live verification.
- [`spotify/`](spotify/AGENTS.md) — Spotify launches, automatic Spicetify application and Atlas Glass.
- [`system/`](system/AGENTS.md) — Privileged installation, recovery, and pinned compositor packages.
- [`theme-engine/`](theme-engine/AGENTS.md) — Theme state, generation, publication, and cursor artwork.
- [`umbriel/`](umbriel/AGENTS.md) — Native Umbriel configuration and session wiring.
- [`uwsm/`](uwsm/AGENTS.md) — Session environment and graphical app launch integration.
- [`verify/`](verify/AGENTS.md) — Fresh-install and isolated integration checks.
- [`vscodium/`](vscodium/AGENTS.md) — Editor defaults and terminal-backed desktop entries.
- [`wallpapers/`](wallpapers/AGENTS.md) — Wallpaper collections, provenance, and credits.
- [`wsl/`](wsl/AGENTS.md) — Arch WSL2, Weaselway, and Windows display and input support.
