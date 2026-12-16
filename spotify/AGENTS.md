# Spotify

## Purpose

Ship the Atlas Glass Spicetify theme and Spotify launcher for Arch and WSL.

## Ownership

- `.config/atlas-spotify/` supplies the palette and CSS. The compositor profiles supply window opacity.
- `.local/share/applications/spotify.desktop` routes desktop and Spotify URI launches through `.local/bin/spotify`. Preserve `.config/spotify-flags.conf` and literal command arguments.

## Local Contracts

- Use the packaged `/usr/bin/spicetify` on a private client under `${XDG_CACHE_HOME:-$HOME/.cache}/atlas-spotify`. Keep both CLI configuration and backup state isolated. Never modify package files, relax permissions or require an existing login.
- Rebuild on the next launch after client, archive, CLI, launcher or theme changes. Serialize builds, verify CSS injection before marking a client ready, and fall back to `/usr/bin/spotify` on preparation failure.

## Work Guidance

- Inspect `apply.log` inside the cache and check the window through the normal Spotify desktop entry.

## Verification

- Run `python verify/spotify-test.py` with the Arch packages installed.

## Child DOX Index
