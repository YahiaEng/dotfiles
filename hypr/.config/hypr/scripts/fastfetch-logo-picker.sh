#!/usr/bin/env bash
set -euo pipefail

state="$HOME/.local/state/theme"
logo_state="$state/fastfetch-logo"
art="$HOME/.config/fastfetch/art"
logos=(arch star cyberpunk_mask illuminati random none)

current_logo() {
    local saved
    saved=$(cat "$logo_state" 2>/dev/null || true)
    for name in "${logos[@]}"; do
        if [[ $saved == "$name" ]]; then printf '%s\n' "$saved"; return; fi
    done
    printf '%s\n' arch
}

set_logo() {
    local candidate=$1 name temporary
    for name in "${logos[@]}"; do
        if [[ $candidate == "$name" ]]; then
            mkdir -p "$state"
            temporary=$(mktemp "$state/.fastfetch-logo.XXXXXX")
            if ! printf '%s\n' "$name" > "$temporary" || ! mv -T "$temporary" "$logo_state"; then
                rm -f "$temporary"
                return 1
            fi
            return 0
        fi
    done
    printf 'Invalid Fastfetch logo: %s\n' "$candidate" >&2
    return 1
}

case "${1:-}" in
    --list) printf '%s\n' "${logos[@]}"; exit ;;
    --current) current_logo; exit ;;
    --menu) current_logo; printf '%s\n' "${logos[@]}"; exit ;;
    --set) set_logo "${2:-}"; exit ;;
    --preview)
        case "${2:-}" in
            arch|star|cyberpunk_mask|illuminati) sed -E 's/\$[1-9]//g' "$art/$2.txt" ;;
            random) printf '%s\n' "Choose a text logo for each new shell." ;;
            none) printf '%s\n' "Show only the system information." ;;
        esac
        exit
        ;;
esac

# This picker runs in the current terminal and serves as the desktop fallback.
source "$state/fzf-colors.conf" 2>/dev/null || true
active=$(current_logo)
script=$(printf '%q' "$0")
selected=$(printf '%s\n' "${logos[@]}" | fzf \
    --prompt 'Fastfetch logo > ' --header "Current: $active" \
    --preview "bash $script --preview {}" --preview-window 'right:55%') || exit 0
set_logo "$selected"
