#!/usr/bin/env bash

if [[ $# == 1 && "$1" == --get ]]; then
    file="$HOME/.local/state/theme/appearance.json"
    if [[ -s "$file" ]]; then
        exec jq -er '.desktop // "atlas"' "$file"
    fi
    printf '%s\n' atlas
    exit
fi

echo 'motion-switch.sh: motion follows the desktop. Select one in Appearance or run theme-apply --desktop DESKTOP.' >&2
exit 2
