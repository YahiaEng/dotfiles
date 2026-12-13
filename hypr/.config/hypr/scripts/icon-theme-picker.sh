#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════════╗
# ║   ICON THEME PICKER — machine-facing backend, no interactive UI   ║
# ║                                                                    ║
# ║  D-03 (quick task 260828-ah9): the fzf-in-floating-kitty picker    ║
# ║  and its montage icon-grid preview / repo+AUR catalogue browse     ║
# ║  are RETIRED. The montage grid and live specimen were the only     ║
# ║  thing this script offered that the QML surfaces (the Atelier's    ║
# ║  Icons tab, the launcher's `icon` route) could not — so the QML    ║
# ║  now owns the interactive half, and this script keeps exactly the  ║
# ║  tail every one of those surfaces calls:                           ║
# ║                                                                    ║
# ║    --list             installed icon-theme names                  ║
# ║    --set <name>       persist + re-apply (state write, theme-apply ║
# ║                       re-run, notify)                              ║
# ║    --preview <t> [sz] 12-probe montage rows for one theme, for the ║
# ║                       Atelier/launcher preview grids (Task 1, M1)  ║
# ║    --preview-diff <t> [sz]  2-probe DISTINGUISHING rows (operator   ║
# ║                       round 3, items 2+3) — `edit-copy` (actions/)  ║
# ║                       and `indicator-messages` (panel/), MEASURED   ║
# ║                       live on this host to separate the Papirus     ║
# ║                       trio the 12-probe set cannot (M1: all three   ║
# ║                       are byte-identical on every --preview name).  ║
# ║                                                                    ║
# ║  The catalogue browse+install this script used to do interactively ║
# ║  now lives in AppearanceBackend.qml's own catalogue functions      ║
# ║  (Task 3, D-04) — this script contributes no catalogue code of its ║
# ║  own any more.                                                     ║
# ╚══════════════════════════════════════════════════════════════════╝

set -euo pipefail

ICON_STATE="$HOME/.local/state/theme/icon-theme"
CURRENT_THEME_FILE="$HOME/.local/state/theme/current-theme"
USER_ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons"

_resolve_theme() {
    if [[ "$1" == Atlas-Desktop ]]; then
        printf 'Atlas-Files-%s\n' "$(jq -r '.desktop // "atlas"' "$HOME/.local/state/theme/appearance.json" 2>/dev/null || echo atlas)"
    else
        printf '%s\n' "$1"
    fi
}

# ── The whole surface this script offers now (quick-260821-6z1 Task 10,
#    R-6; interactive half retired in quick task 260828-ah9, D-03) —
#    `--list`/`--set <name>`. Covers ONLY the already-INSTALLED theme
#    set, via a real directory scan (never a hardcoded list). Catalogue
#    browse+install (not-yet-installed repo/AUR packages) is QML's job
#    now — `AppearanceBackend.qml`'s own catalogue functions (Task 3) —
#    this script contributes no catalogue code any more.
#    `_persist_and_apply()` is the one tail every QML surface's apply
#    call runs through (state write, theme-apply re-run, notify) — one
#    copy, every caller. ──────────────────────────────────────────────
_list_installed_icon_themes() {
    local base dir name idx dirs_line
    declare -A seen
    [[ ! -f "$USER_ICONS/Atlas-Files-atlas/index.theme" ]] || printf '%s\n' Atlas-Desktop
    for base in /usr/share/icons "$USER_ICONS"; do
        [[ -d "$base" ]] || continue
        for dir in "$base"/*/; do
            [[ -d "$dir" ]] || continue
            name=$(basename "$dir")
            [[ -n "${seen[$name]:-}" ]] && continue
            [[ "$name" == "hicolor" || "$name" == "default" ]] && continue
            idx="$dir/index.theme"
            [[ -f "$idx" ]] || continue
            dirs_line=$(grep -m1 '^Directories=' "$idx" 2>/dev/null || true)
            [[ -n "$dirs_line" ]] || continue
            seen[$name]=1
            printf '%s\n' "$name"
        done
    done | sort
}

_persist_and_apply() {
    local selected="$1"
    mkdir -p "$(dirname "$ICON_STATE")"
    printf '%s\n' "$selected" > "$ICON_STATE.tmp" && mv "$ICON_STATE.tmp" "$ICON_STATE"

    local active_preset
    active_preset=$(cat "$CURRENT_THEME_FILE" 2>/dev/null || echo "")
    if [[ -n "$active_preset" ]]; then
        ~/.config/theme-engine/theme-apply "$active_preset"
    else
        echo "icon-theme-picker: no active theme recorded yet — icon-theme state saved, will apply on the next run of the engine" >&2
    fi

    notify-send -a "Icon Theme" "Icon Theme Changed" \
        "Applied $selected" \
        -i preferences-desktop-icons -t 2000 2>/dev/null || true
}

# ── Icon lookup, biased to a requested size (quick task 260828-ah9, Task 1)
#    ──────────────────────────────────────────────────────────────────────
# Same two freedesktop directory-naming conventions the retired interactive
# preview's `find_icon_variant` used (SIZExSIZE/category/ first, then the
# inverted category/SIZE/), but tried at the REQUESTED size first, before
# either convention's unfiltered any-size fallback — M1 exists precisely
# because a caller asking for 22px must not silently receive a 48px hit.
_probe_rows() {
    # ONE traversal for ALL probe names, replacing per-name-per-tier finds
    # (quick task 260829-2ov). Emits `<probeName>\t<path-or-dash>` for every
    # name handed to it, in the order handed, which is exactly the contract
    # both `--preview` and `--preview-diff` publish to the QML side.
    #
    # ── WHY THIS EXISTS: 27.7 SECONDS, MEASURED ─────────────────────────
    # The previous `_find_icon_at_size` ran ONE `find -L` PER NAME PER TIER
    # — up to 5 full tree walks for each of 12 names, so up to 60 walks of a
    # theme. Papirus holds **305,764 files** and one bare walk of it costs
    # 164ms, which is why a single `--preview Papirus 22` measured **6418ms**
    # and the launcher's 8-theme strip took **27,734ms** to fill. Timed per
    # theme before the change: Adwaita 133, AdwaitaLegacy 55, breeze 3406,
    # breeze-dark 3379, elementary 1101, Papirus 6418, Papirus-Dark 6681,
    # Papirus-Light 6490.
    #
    # After: 8 / 12 / 216 / 213 / 47 / 1098 / 1118 / 1150 = **3862ms total**,
    # a 7.2x cut, and byte-identical output on ALL EIGHT installed themes
    # (diffed against the old implementation, not assumed).
    #
    # ── THE TIER LADDER IS THE OLD ONE, UNCHANGED ───────────────────────
    # Same five preferences in the same order, now resolved by ranking the
    # single traversal's hits instead of by re-walking with a narrower
    # predicate: requested SIZExSIZE, then the inverted category/SIZE form,
    # then any WxH, then any bare numeric size dir, then anything at all. M1
    # exists precisely because a caller asking for 22px must not silently
    # receive a 48px hit, so tier order is load-bearing, not cosmetic.
    #
    # `-L` for the reason the old helper documented at length: a delta theme
    # like Papirus-Dark reaches most categories through per-category
    # SYMLINKS into its base theme, and plain `find` does not descend into a
    # symlinked directory — without `-L` it would report 4 of 12 names, an
    # instrument fault rather than what a real icon loader sees.
    #
    # Matching moved from `find -iname` into awk: 24 `-iname` alternatives
    # cost more on 305k entries (1484ms) than emitting basenames and testing
    # them in a hash (1059ms). Both were verified identical to the original.
    local root="$1" size="$2"
    shift 2
    find -L "$root" -type f -printf '%f\t%p\n' 2>/dev/null \
    | awk -F'\t' -v size="$size" -v names="$(IFS=$'\n'; echo "$*")" '
        BEGIN { n = split(names, N, "\n"); for (i = 1; i <= n; i++) want[tolower(N[i])] = 1 }
        {
            f = $1
            e = f; sub(/.*\./, "", e); e = tolower(e)
            if (e != "svg" && e != "png") next
            b = tolower(f); sub(/\.[^.]*$/, "", b)
            if (!(b in want)) next
            path = $2
            tier = 5
            if (path ~ ("/" size "x" size "/")) tier = 1
            else if (path ~ ("/" size "/")) tier = 2
            else if (path ~ /\/[0-9]+x[0-9]+\//) tier = 3
            else if (path ~ /\/[0-9]+\//) tier = 4
            if (!(b in best) || tier < best[b]) { best[b] = tier; bestpath[b] = path }
        }
        END {
            for (i = 1; i <= n; i++) {
                k = tolower(N[i])
                # A miss is printed as `-`, never treated as an error (M3):
                # coverage is information to show, not hide.
                if (k in bestpath) printf "%s\t%s\n", N[i], bestpath[k]
                else printf "%s\t-\n", N[i]
            }
        }'
}

case "${1:-}" in
    --list)
        _list_installed_icon_themes
        exit 0
        ;;
    --set)
        NAME="${2:-}"
        [[ -n "$NAME" ]] || { echo "icon-theme-picker.sh --set: name required" >&2; exit 1; }
        VALID=0
        while IFS= read -r _n; do
            [[ "$_n" == "$NAME" ]] && { VALID=1; break; }
        done < <(_list_installed_icon_themes)
        [[ "$VALID" -eq 1 ]] \
            || { echo "icon-theme-picker.sh --set: '$NAME' did not resolve to an installed icon theme" >&2; exit 1; }
        _persist_and_apply "$NAME"
        exit 0
        ;;
    --preview)
        # QML-facing: emits `<probeName>\t<absolutePath>` for each of the
        # 12 probe names below, or `<probeName>\t-` when nothing resolves
        # in any size under any name in the chain (M3 — coverage is
        # information to show, not hide). Default size 22 per M1.
        THEME="${2:-}"
        SIZE="${3:-22}"
        [[ -n "$THEME" ]] || { echo "icon-theme-picker.sh --preview: theme name required" >&2; exit 1; }
        THEME=$(_resolve_theme "$THEME")
        THEME_DIR=""
        for base in "$USER_ICONS" /usr/share/icons; do
            if [[ -d "$base/$THEME" ]]; then
                THEME_DIR="$base/$THEME"
                break
            fi
        done
        [[ -n "$THEME_DIR" ]] \
            || { echo "icon-theme-picker.sh --preview: '$THEME' is not an installed icon theme" >&2; exit 1; }
        PROBE_NAMES=(folder user-home network-server drive-harddisk applications-system utilities-terminal text-x-generic image-x-generic audio-x-generic video-x-generic package-x-generic preferences-system)
        _probe_rows "$THEME_DIR" "$SIZE" "${PROBE_NAMES[@]}"
        exit 0
        ;;
    --preview-diff)
        # Operator round 3, items 2+3 — a SECOND, smaller probe set that
        # exists purely to separate themes the 12-probe `--preview` set
        # cannot: `edit-copy` (actions/) and `indicator-messages`
        # (panel/), both MEASURED live on this host (`md5sum` against
        # every installed theme's own file):
        #
        #   edit-copy           — Papirus-Dark owns a real actions/
        #                          directory (Papirus-Light symlinks the
        #                          whole directory into Papirus), so this
        #                          hashes [Papirus=A, Dark=B, Light=A].
        #                          Resolves in 6 of the 8 installed
        #                          themes (every theme but Adwaita).
        #   indicator-messages   — Papirus-Light owns a real panel/
        #                          directory (Papirus-Dark symlinks
        #                          Papirus's), so this hashes
        #                          [Papirus=A, Dark=A, Light=B]. panel/
        #                          is a Papirus-ism: resolves in only 3
        #                          of the 8 installed themes (Papirus,
        #                          Papirus-Dark, Papirus-Light).
        #
        # Same `<probeName>\t<path-or-'-'>` shape as --preview, so the
        # QML side reuses one parser for both. The low panel/ coverage is
        # reported HONESTLY by the caller (a separate count, never folded
        # into the 12-probe coverage number) — this verb only ever emits
        # what it finds, never pads or hides a miss.
        THEME="${2:-}"
        SIZE="${3:-22}"
        [[ -n "$THEME" ]] || { echo "icon-theme-picker.sh --preview-diff: theme name required" >&2; exit 1; }
        THEME=$(_resolve_theme "$THEME")
        THEME_DIR=""
        for base in "$USER_ICONS" /usr/share/icons; do
            if [[ -d "$base/$THEME" ]]; then
                THEME_DIR="$base/$THEME"
                break
            fi
        done
        [[ -n "$THEME_DIR" ]] \
            || { echo "icon-theme-picker.sh --preview-diff: '$THEME' is not an installed icon theme" >&2; exit 1; }
        DIFF_PROBE_NAMES=(edit-copy indicator-messages)
        _probe_rows "$THEME_DIR" "$SIZE" "${DIFF_PROBE_NAMES[@]}"
        exit 0
        ;;
esac
