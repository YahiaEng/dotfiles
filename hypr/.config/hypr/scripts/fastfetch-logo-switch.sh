#!/usr/bin/env bash
set -euo pipefail
if command -v qs >/dev/null 2>&1 && [[ $(qs ipc call launcher open fastfetchlogo 2>/dev/null) == launcher ]]; then
    exit 0
fi
exec "$HOME/.config/hypr/scripts/atlas-terminal" --app-id fastfetch-logo-picker --title "Fastfetch logo" -- "$HOME/.config/hypr/scripts/fastfetch-logo-picker.sh"
