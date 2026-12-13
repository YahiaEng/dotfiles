#!/usr/bin/env bash
# Combine idle, fullscreen and gaming requests into one state for Quickshell.
# The writer lock covers the intent update and atomic publication. The shell
# watches the publication, so a blocked IPC process cannot hold up a resume.
#
# Usage: bar-visibility.sh <idle|fullscreen|gaming> <hide|show>
#        bar-visibility.sh keybind toggle
#        bar-visibility.sh <reassert|status>

set -euo pipefail

INTENT_DIR="$HOME/.cache/bar-visibility.d"
OVERRIDE_FILE="$INTENT_DIR/.override"
STATUS_FILE="$INTENT_DIR/.state"
LOCK_FILE="$INTENT_DIR/.owner.lock"

_acquire_lock() {
    exec 8>"$LOCK_FILE" || return 0
    flock 8 2>/dev/null || true
}

_write_state_file() {
    local name="$1" tmp
    shift
    tmp=$(mktemp "$INTENT_DIR/.${name#.}.XXXXXX")
    if ! { printf '%s\n' "$@" > "$tmp" && mv -f "$tmp" "$INTENT_DIR/$name"; }; then
        rm -f "$tmp"
        return 1
    fi
}

_read_intent() {
    local source="$1"
    cat "$INTENT_DIR/$source" 2>/dev/null || echo "show"
}

# ── Compute the current state ────────────────────────────────────────
# Sets: BASE_UNION (show|hide), HIDE_SOURCES (array of sources currently
# saying hide), COMPUTED (show|hide), OVERRIDE_ACTIVE (0|1), STATUS
# (visible|hidden-idle|hidden-hard). Self-heals a stale override file as
# a side effect (an override whose recorded base_at_set no longer
# matches the live base_union) — safe for read-only callers (`status`)
# since discarding a dead file is idempotent and never itself actuates
# the bar.
_compute() {
    HIDE_SOURCES=()
    local s
    for s in idle fullscreen gaming; do
        if [[ "$(_read_intent "$s")" == "hide" ]]; then
            HIDE_SOURCES+=("$s")
        fi
    done

    if [[ ${#HIDE_SOURCES[@]} -gt 0 ]]; then
        BASE_UNION="hide"
    else
        BASE_UNION="show"
    fi

    local override_value="" override_base_at_set=""
    if [[ -f "$OVERRIDE_FILE" ]]; then
        { read -r override_value; read -r override_base_at_set; } < "$OVERRIDE_FILE" 2>/dev/null || true
    fi

    if [[ -n "$override_value" && "$override_base_at_set" == "$BASE_UNION" ]]; then
        COMPUTED="$override_value"
        OVERRIDE_ACTIVE=1
    else
        if [[ -n "$override_value" ]]; then
            # Stale: the condition this override was overriding has
            # changed since it was set. An override must never outlive
            # the condition it was overriding (D-02).
            rm -f "$OVERRIDE_FILE" 2>/dev/null || true
        fi
        COMPUTED="$BASE_UNION"
        OVERRIDE_ACTIVE=0
    fi

    if [[ "$COMPUTED" == "show" ]]; then
        STATUS="visible"
    else
        # D-04: a hard-hiding source (fullscreen/gaming) among the
        # CURRENTLY declared intents always dominates a mere idle dim.
        # An active override forcing "hide" is also hard — by
        # construction (see _cmd_keybind_toggle below) an active override
        # only exists when base_union hasn't changed since it flipped
        # the PREVIOUSLY computed value, so an active override's value
        # never equals a bare idle-only base_union; treating any
        # override-driven hide as an explicit, hard, want-the-pixels-back
        # action (never a mere idle hide) is the correct, conservative
        # reading.
        if [[ "$OVERRIDE_ACTIVE" -eq 0 && ${#HIDE_SOURCES[@]} -eq 1 && "${HIDE_SOURCES[0]}" == "idle" ]]; then
            STATUS="hidden-idle"
        else
            STATUS="hidden-hard"
        fi
    fi
}

_publish() {
    local force="$1" last=""
    _compute
    if [[ -f "$STATUS_FILE" ]]; then
        read -r last < "$STATUS_FILE" || true
    fi
    if [[ "$force" == 1 || "$last" != "$STATUS" ]]; then
        _write_state_file .state "$STATUS"
    fi
}

_cmd_keybind_toggle() {
    _compute
    local new_override_value
    if [[ "$COMPUTED" == "show" ]]; then
        new_override_value="hide"
    else
        new_override_value="show"
    fi
    _write_state_file .override "$new_override_value" "$BASE_UNION"
}

main() {
    mkdir -p "$INTENT_DIR"
    # WR-01: take the owner lock BEFORE reading any intent, so the entire
    # compute→publish critical section is serialized against the other
    # three actors. Must follow `mkdir -p "$INTENT_DIR"` (the lock file
    # lives inside it).
    _acquire_lock

    local verb="${1:-}"

    case "$verb" in
        status)
            _compute
            echo "$STATUS"
            ;;
        reassert)
            _publish 1
            ;;
        keybind)
            local action="${2:-}"
            if [[ "$action" != "toggle" ]]; then
                echo "bar-visibility.sh: 'keybind' requires 'toggle'" >&2
                exit 1
            fi
            _cmd_keybind_toggle
            _publish 0
            ;;
        idle|fullscreen|gaming)
            local state="${2:-}"
            if [[ "$state" != "hide" && "$state" != "show" ]]; then
                echo "bar-visibility.sh: '$verb' requires 'hide' or 'show'" >&2
                exit 1
            fi
            _write_state_file "$verb" "$state"
            _publish 0
            ;;
        *)
            # T-08-05: reject BEFORE any path is ever built from this
            # value — <source> is only ever used inside the matched
            # branches above, never here.
            echo "bar-visibility.sh: unknown source/verb '$verb' (expected idle|fullscreen|gaming|keybind|reassert|status)" >&2
            exit 1
            ;;
    esac
}

main "$@"
