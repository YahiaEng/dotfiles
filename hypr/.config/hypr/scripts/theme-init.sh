#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════╗
# ║              THEME INIT (login)                      ║
# ║   Thin caller: reads the saved theme (D-10 fallback), ║
# ║   sets the wallpaper (D-19), and calls theme-apply.   ║
# ╚══════════════════════════════════════════════════════╝

# IN-01: deliberately NO `set -euo pipefail` here, unlike theme-apply/
# wallpaper-visibility.sh's own sibling entrypoints. This script's
# contract is "thin caller, never blocks" — the final `exec theme-apply
# "$THEME"` line below MUST always run, even if the best-effort `awww`
# preview call above it fails transiently (e.g. the compositor's own
# animated-wallpaper daemon not yet ready at the very start of login).
# Adding `set -e` would let that single early-login failure abort this
# script before `exec` ever runs, silently skipping theme-apply and
# leaving the desktop unthemed at login — a worse outcome than the
# `awww` call itself failing quietly. Left un-set on purpose, not an
# oversight.
STATE_FILE="$HOME/.local/state/theme/current-theme"
# D-19-45: pointer moved from the stow-managed Wallpapers directory into
# engine-owned state — same symlink, new home.
WALLPAPER="$HOME/.local/state/theme/current.jpg"

THEME_APPLY="$HOME/.config/theme-engine/theme-apply"

# UWSM starts the optional compositors' wallpaper services independently of
# their startup hooks. Wait for an actual output before restoring the still.
if [[ ${1:-} == --restore-wallpaper ]]; then
    [[ -f "$WALLPAPER" ]] || exit 0
    deadline=$((SECONDS + 6))
    while (( SECONDS < deadline )); do
        if [[ -n $(timeout 1 awww query 2>/dev/null) ]]; then
            exec awww img "$WALLPAPER" --transition-type none
        fi
        sleep .1
    done
    echo "Wallpaper restore: awww did not report an output within six seconds" >&2
    exit 1
fi

THEME=$(cat "$STATE_FILE" 2>/dev/null || echo "catppuccin")

# Wallpaper-setting is owned by the picker/init, never by matugen (D-19).
if [[ ${1:-} != --theme-only && -f "$WALLPAPER" ]]; then
    awww img "$WALLPAPER" \
        --transition-type center \
        --transition-duration 1 \
        --transition-fps 165
fi

# Load the optional cursor plugin in the background during login.
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    ~/.config/hypr/scripts/hyprpm-complete.sh >/dev/null 2>&1 &
fi

THEME_APPLY_QUIET=1 exec "$THEME_APPLY" "$THEME"
