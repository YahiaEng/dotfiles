#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════╗
# ║        NETWORK MANAGER (nmtui) — launcher            ║
# ║  Opens a floating kitty running nmtui                ║
# ╚══════════════════════════════════════════════════════╝
# D-17: no new GUI package — NetworkManager already manages the network
# and nmtui ships with it. Follows fastfetch-logo-switch.sh's exact
# launcher-shim shape; --class/--title values are locked by 07-UI-SPEC.md.

exec "$HOME/.config/hypr/scripts/atlas-terminal" --app-id network-manager --title "Network" --compact -- nmtui
