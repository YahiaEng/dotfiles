#!/usr/bin/env bash
# Select an animation style and re-render the current theme.

set -euo pipefail

# The deployed (stowed) location first — this is what every real install
# and every verify run against a live theme-apply actually has, regardless
# of whether THIS script itself is being invoked via its stowed symlink or
# directly from a repo checkout (`cd`, unlike `readlink -f`, does not
# resolve a symlinked directory, so a SCRIPT_DIR-relative path here would
# be wrong exactly in the stowed-invocation case). Falls back to a
# repo-relative guess only for the rare case this runs before the repo has
# ever been stowed.
MOTION_LIB="$HOME/.config/theme-engine/lib/motion.sh"
if [[ ! -f "$MOTION_LIB" ]]; then
    SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
    MOTION_LIB="$(cd -- "$SCRIPT_DIR/../../.." &>/dev/null && pwd)/theme-engine/.config/theme-engine/lib/motion.sh"
fi
if [[ ! -f "$MOTION_LIB" ]]; then
    echo "motion-switch.sh: cannot find lib/motion.sh (looked under ~/.config/theme-engine and under the repo)" >&2
    exit 1
fi
# shellcheck source=theme-engine/.config/theme-engine/lib/motion.sh
source "$MOTION_LIB"

CURRENT_THEME_FILE="$HOME/.local/state/theme/current-theme"
THEME_APPLY="$HOME/.config/theme-engine/theme-apply"

usage() {
    echo "Usage: motion-switch.sh <style|--get|--list|--list-details>" >&2
    echo "Valid styles:" >&2
    if [[ -s "$MOTION_JSON" ]] && jq -e . "$MOTION_JSON" >/dev/null 2>&1; then
        jq -r '.styles | keys[]' "$MOTION_JSON" 2>/dev/null | while IFS= read -r p; do
            echo "  - $p" >&2
        done
    else
        echo "  (motion.json unreadable — cannot enumerate styles)" >&2
    fi
}

# Keep the tab-separated listing available for CLI callers.
list_styles() {
    if [[ ! -s "$MOTION_JSON" ]] || ! jq -e . "$MOTION_JSON" >/dev/null 2>&1; then
        echo "motion-switch.sh: $MOTION_JSON is missing, empty, or not valid JSON" >&2
        return 1
    fi
    echo "Motion styles:"
    jq -r '.styles | to_entries[] | "\(.key)\t\(.value.label // .key)"' "$MOTION_JSON" | \
        while IFS=$'\t' read -r key label; do
            printf '  %s\t%s\n' "$key" "$label"
        done
}

list_details() {
    jq '[.styles | to_entries[] | {
        value: .key, display: .value.label, description: .value.description
    }]' "$MOTION_JSON"
}

_trigger_theme_apply() {
    local current_theme
    current_theme="$(cat "$CURRENT_THEME_FILE" 2>/dev/null || echo "catppuccin")"

    if [[ -x "$THEME_APPLY" ]]; then
        # Re-render only: the COLOUR theme is unchanged, so suppress
        # theme-apply's "Theme Applied — Switched to X" toast, which would
        # otherwise announce a colour-theme switch that never happened.
        # Errors inside theme-apply still notify.
        THEME_APPLY_QUIET=1 "$THEME_APPLY" "$current_theme"
        return $?
    else
        echo "motion-switch.sh: $THEME_APPLY not found or not executable — could not re-render the selected style" >&2
        return 1
    fi
}

apply_motion_style() {
    local value="$1" file="$MOTION_STYLE_FILE"
    local previous dir
    dir="$(dirname "$file")"
    mkdir -p "$dir"
    (
        # Serialize switches from Settings, the dashboard and the CLI.
        flock -x 9
        theme_engine_seed_motion_style
        previous="$(cat "$file" 2>/dev/null || true)"
        printf '%s\n' "$value" > "$file.tmp"
        mv "$file.tmp" "$file"
        if _trigger_theme_apply 9<&-; then
            return 0
        fi
        # A reload can fail after the render has already been committed.
        if ! jq -e --arg value "$value" \
            '.motion_style == $value' "$dir/motion.json" >/dev/null 2>&1; then
            printf '%s\n' "$previous" > "$file.tmp"
            mv "$file.tmp" "$file"
        fi
        return 1
    ) 9<"$dir"
}

if [[ $# -lt 1 ]]; then
    usage
    exit 1
fi

case "$1" in
    --help|-h)
        usage
        exit 0
        ;;
    --list)
        list_styles
        exit $?
        ;;
    --list-details)
        list_details
        exit $?
        ;;
    --get)
        theme_engine_read_motion_style
        exit 0
        ;;
esac

if [[ $# -ne 1 ]]; then
    usage
    exit 1
fi

if ! STYLE="$(theme_engine_resolve_motion_style "$1")"; then
    echo "motion-switch.sh: unknown style '$1'" >&2
    usage
    exit 1
fi

apply_motion_style "$STYLE"
