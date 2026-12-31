# VSCodium and desktop entries

## Purpose

Own VSCodium defaults, native window flags, and associated desktop entries.

## Ownership

- `.config/VSCodium/` holds scoped application settings. `.local/share/applications/` includes the terminal-backed editor and file manager entries.

## Local Contracts

- Preserve user-owned VSCodium settings during Stow and theme publication. Terminal-backed entries use `atlas-terminal` and keep their MIME arguments intact.
- Leave color and file icon themes out of the Stow seed. Atlas selects the built-in Modern base by mode and manages workbench colors, syntax, fonts and all terminal slots. Keep the user's file icons, custom TextMate rules, unrelated preferences and comments intact.

## Work Guidance

- Verify the actual file association and app launch path when changing an entry.

## Verification

- Use `desktop-file-validate` for changed desktop files and `verify/theme-publication-test.sh` for managed settings.

## Child DOX Index
