#!/usr/bin/env bash
# Zen assigns every new window the same app ID. Focus AI before requesting
# the window, since the page title only becomes available after mapping.
set -euo pipefail
url=${1:?usage: ai-webapp-launch.sh <url>}
"$HOME/.config/hypr/scripts/ai-workspace.sh" --focus-only
exec uwsm app -- zen-browser --new-window "$url"
