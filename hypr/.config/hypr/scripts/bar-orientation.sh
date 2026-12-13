#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 1 ]]; then
    echo "Usage: bar-orientation.sh horizontal|vertical" >&2
    exit 1
fi
exec "$HOME/.config/theme-engine/theme-apply" --orientation "$1"
