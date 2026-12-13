#!/usr/bin/env bash
# Resolve the motion profile from the active desktop.
MOTION_JSON="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)/motion.json"

# Hyprland measures animation durations in deciseconds.
MOTION_HYPR_SPEED_DIVISOR_DS=100
MOTION_HYPR_MAX_SPEED=100.00

theme_engine_read_motion_desktop() {
    if [[ -s "${ATLAS_APPEARANCE_PLAN:-}" ]]; then
        jq -er .desktop "$ATLAS_APPEARANCE_PLAN"
    elif [[ -s "$HOME/.local/state/theme/appearance.json" ]]; then
        jq -er '.desktop // "atlas"' "$HOME/.local/state/theme/appearance.json"
    else
        printf '%s\n' atlas
    fi
}

# Merge shared durations, easings and semantic overrides. The desktop owns the entire
# Hyprland override table so omitted nodes inherit from their parent.
theme_engine_build_effective_motion_json() {
    local out_path="$1"
    local style="$2"
    jq --arg style "$style" '
        . as $m
        | ($m.profiles[$style] // error("unknown desktop profile: " + $style)) as $ov
        | $m
        | .durations = ($m.durations + $ov.durations + {workspace: $ov.workspace.duration_ms})
        | .workspace = $ov.workspace
        | .window = $ov.window
        | .shell_steps = $ov.shell_steps
        | .panel_travel = $ov.panel_travel
        | .panel_scale = $ov.panel_scale
        | .easings += ({
            "spatial-in": ($ov.panel_curve // $ov.curve),
            "spatial-out": ($ov.panel_curve // $ov.curve),
            "spatial-move": $ov.curve,
            "effects": $ov.curve, "window-open": $ov.curve, "window-close": $ov.curve,
            "window-move": $ov.curve, "workspace": $ov.workspace.fallback_curve
          })
        | ($ov.window | if .style == "popin" then "popin " + (.scale | tostring) + "%"
                        elif .style == "none" then "fade" else .style end) as $window_style
        | .hypr_leaves += ({
            "windows_in": {curve: "window-open", style: $window_style},
            "windows_out": {curve: "window-close", style: $window_style},
            "workspaces": {curve: "workspace", style: $ov.workspace.fallback_style}
          })
        | if $ov.window.style == "none" then
            .hypr_leaves |= with_entries(if (.key | test("^(windows|fade)(_|$)"))
                 then .value.enabled = false else . end)
          else . end
    ' "$MOTION_JSON" > "$out_path"
}

# theme_engine_validate_motion_values <effective-json> <style>
# D-02(a) render-time guard — the ONLY guard that reaches the Hyprland and
# GTK4 targets (neither has a readback, and GTK4 silently drops a single bad
# rule rather than failing loud). Asserts the two-layer schema is
# well-formed and every semantic reference resolves to a positive duration
# BEFORE a single byte is written. Diagnoses the offending token to stderr
# and returns non-zero on any violation — theme-apply already routes a
# non-zero theme_engine_generate into .last-render-error.log and leaves the
# desktop unchanged.
theme_engine_validate_motion_values() {
    local motion_json_effective="$1"
    local style="$2"

    if [[ ! -s "$MOTION_JSON" ]] || ! jq -e . "$MOTION_JSON" >/dev/null 2>&1; then
        echo "motion.sh: $MOTION_JSON is missing, empty, or not valid JSON" >&2
        return 1
    fi
    if [[ ! -s "$motion_json_effective" ]] || ! jq -e . "$motion_json_effective" >/dev/null 2>&1; then
        echo "motion.sh: effective motion document for style '$style' is missing, empty, or not valid JSON" >&2
        return 1
    fi

    if ! jq -e '(.durations // {}) | length > 0' "$motion_json_effective" >/dev/null 2>&1; then
        echo "motion.sh: motion.json 'durations' layer is missing or empty" >&2
        return 1
    fi
    if ! jq -e '(.easings // {}) | length > 0' "$motion_json_effective" >/dev/null 2>&1; then
        echo "motion.sh: motion.json 'easings' layer is missing or empty" >&2
        return 1
    fi
    if ! jq -e '(.semantic // {}) | length > 0' "$motion_json_effective" >/dev/null 2>&1; then
        echo "motion.sh: motion.json 'semantic' layer is missing or empty" >&2
        return 1
    fi

    # A stored easing omits the trailing (1,1) endpoint, which the QML writer
    # appends. Qt's BezierSpline layout is SIX numbers per cubic segment
    # (c1x,c1y,c2x,c2y,endX,endY), so a stored curve of n segments is 6n-2
    # numbers: 4 for one segment, 10 for two, 16 for three. The rule is
    # therefore `length % 6 == 4`, not `length == 4` — the latter held until
    # 2026-08-25 and correctly refused Caelestia's two-segment MD3
    # `emphasized` curve, blocking the render rather than shipping a
    # truncated one. Widened, not removed: 5, 6 or 8 numbers are still hard
    # errors, and a single-cubic curve is still exactly 4.
    local bad_easings
    bad_easings="$(jq -r '
        .easings | to_entries[]
        | select((.value | type != "array") or ((.value | length) % 6 != 4)
                 or ([.value[] | (type != "number") or isnan or isinfinite] | any))
        | .key' "$motion_json_effective" 2>/dev/null)"
    if [[ -n "$bad_easings" ]]; then
        echo "motion.sh: easing(s) with malformed control points (need 6n-2 finite numbers: 4, 10, 16, ...): $bad_easings" >&2
        return 1
    fi

    local bad_refs
    bad_refs="$(jq -r '
        .durations as $D | .easings as $E
        | .semantic | to_entries[]
        | select(($D[.value.duration] // null) == null or ($E[.value.easing] // null) == null)
        | .key' "$motion_json_effective" 2>/dev/null)"
    if [[ -n "$bad_refs" ]]; then
        echo "motion.sh: semantic pair(s) with an unresolvable duration/easing name: $bad_refs" >&2
        return 1
    fi

    local bad_durations
    bad_durations="$(jq -r '
        .durations as $D
        | .semantic | to_entries[]
        | .value.duration as $dn | ($D[$dn]) as $dv
        | select(($dv | type != "number") or ($dv | isnan) or ($dv | isinfinite) or ($dv <= 0))
        | .key' "$motion_json_effective" 2>/dev/null)"
    if [[ -n "$bad_durations" ]]; then
        echo "motion.sh: semantic pair(s) reference a non-positive or non-numeric duration: $bad_durations" >&2
        return 1
    fi

    if ! jq -e '.floor_ms | type == "number" and . > 0' "$motion_json_effective" >/dev/null; then
        echo "motion.sh: floor_ms must be a positive number" >&2
        return 1
    fi

    # 13-01 Task 3G: extend validation to the new .indicators top-level
    # category — same validate-before-any-write discipline, same
    # diagnose-to-stderr shape. (The sibling A/B curve-comparison category
    # and its validation were removed in plan 13-07 alongside the D-21
    # toggle.)
    local bad_indicators
    bad_indicators="$(jq -r '
        .easings as $E
        | (.indicators // {}) | to_entries[]
        | select(
            (.value.duration_ms | type != "number") or (.value.duration_ms | isnan)
            or (.value.duration_ms | isinfinite) or (.value.duration_ms <= 0)
            or (($E[.value.easing] // null) == null)
          )
        | .key' "$motion_json_effective" 2>/dev/null)"
    if [[ -n "$bad_indicators" ]]; then
        echo "motion.sh: indicator(s) with a non-positive/non-finite duration_ms or an unresolvable easing: $bad_indicators" >&2
        return 1
    fi

    local bad_leaves
    bad_leaves="$(jq -r '
        .easings as $easings | .semantic as $semantic
        | .hypr_leaves | to_entries[]
        | .value as $leaf
        | select(
            (.key | test("^[a-z]+(_[a-z]+)*$") | not)
            or (($easings[$leaf.curve] | length) != 4)
            or ($semantic[$leaf.speed_key // $leaf.curve] == null)
            or (($leaf.style // "") | test("^([a-z]+( ([0-9]{1,3}%|top|bottom|left|right))?)?$") | not)
          )
        | .key
    ' "$motion_json_effective")" || return 1
    if [[ -n "$bad_leaves" ]]; then
        echo "motion.sh: invalid Hyprland animation leaves for '$style': $bad_leaves" >&2
        return 1
    fi

    return 0
}

# Render the active desktop profile to a staging directory after validating its tokens.
theme_engine_render_motion_files() {
    local tmp="$1"
    local style floor_ms

    style="$(theme_engine_read_motion_desktop)" || return 1

    if [[ ! -s "$MOTION_JSON" ]] || ! jq -e . "$MOTION_JSON" >/dev/null 2>&1; then
        echo "motion.sh: $MOTION_JSON is missing, empty, or not valid JSON" >&2
        return 1
    fi

    # quick-260821-swp Task 1B.3: build the ONE effective document for the
    # active style (merged easings and semantic pairs, plus the preset
    # Hyprland overrides) BEFORE any other read below — every
    # jq call in this function and in theme_engine_render_hypr_tokens/
    # theme_engine_render_motion_scss (called from here, sharing this local
    # via bash's dynamic scoping) reads THIS file, never $MOTION_JSON
    # directly, so no two writers can ever resolve a style's numbers
    # differently. Cleaned up on every return path via the RETURN trap.
    local motion_eff
    motion_eff="$(mktemp)"
    # A `trap ... RETURN` is a SHELL-level registration, not a
    # function-local one — left armed, it re-fires on the NEXT function
    # return anywhere in the script (including after this function's own
    # local $motion_eff has gone out of scope), which is exactly the
    # "motion_eff: unbound variable" failure this one-shot self-disarm
    # avoids: the handler unregisters itself (`trap - RETURN`) in the same
    # breath it runs, so it fires exactly once, for THIS function's return,
    # and never again.
    trap 'rm -f "$motion_eff"; trap - RETURN' RETURN
    theme_engine_build_effective_motion_json "$motion_eff" "$style" || return 1

    theme_engine_validate_motion_values "$motion_eff" "$style" || return 1
    floor_ms="$(jq -r '.floor_ms' "$motion_eff")"

    # Single shared resolution, TSV: token, easing-name, resolved-ms,
    # clamped(true|false) — every writer below AND the WARN pass read this
    # SAME computation.
    local resolved
    resolved="$(jq -r --argjson floor "$floor_ms" '
        .durations as $D
        | .semantic | to_entries[]
        | .key as $k | .value as $v
        | $D[$v.duration] as $duration
        | (if $duration < $floor then $floor else $duration end) as $clamped
        | [$k, $v.easing, (($clamped | floor) | tostring), ($duration < $floor | tostring)]
        | @tsv
    ' "$motion_eff")"

    # D-09: warn (never fail) on every clamp event, one line per token,
    # through the same channel generate.sh's own render step already logs
    # matugen failures to. Sanitized with the theme-apply/theme-stress-test
    # idiom before it could ever reach a notification.
    while IFS=$'\t' read -r token _easing _ms clamped_flag; do
        [[ -z "$token" ]] && continue
        if [[ "$clamped_flag" == "true" ]]; then
            local warn_msg
            warn_msg="WARN — ${token} collapsed to the ${floor_ms}ms floor in animation style '${style}'."
            warn_msg="$(printf '%s' "$warn_msg" | head -c 200 | tr -d '\000-\011\013\014\016-\037')"
            printf '%s\n' "$warn_msg" >> "${GENERATE_LOG:-/dev/null}"
        fi
    done <<< "$resolved"

    local out_dir="$tmp$STATE_DIR"
    mkdir -p "$out_dir"

    # 13-01 Task 3H: the two TSVs the semantic-scale resolution feeds into
    # the Hyprland writer's $motion_speed_* families below. (The sibling
    # per-slot curve variable family, driven by the D-21 A/B
    # curve-comparison toggle, was removed in plan 13-07 — the six
    # feel-changing slots now reference their settled curve names as
    # literals in animations.conf instead.)
    local speed_semantic
    speed_semantic="$(jq -r --argjson floor "$floor_ms" '
        .durations as $D
        | .semantic | to_entries[]
        | .key as $k | .value as $v
        | $D[$v.duration] as $duration
        | (if $duration < $floor then $floor else $duration end) as $clamped
        | [($k | gsub("-"; "_")), (($clamped | floor) | tostring)]
        | @tsv
    ' "$motion_eff")"

    local speed_indicators
    speed_indicators="$(jq -r --argjson floor "$floor_ms" '
        (.indicators // {}) | to_entries[]
        | .key as $k | .value as $v
        | $v.duration_ms as $duration
        | (if $duration < $floor then $floor else $duration end) as $clamped
        | [($k | gsub("-"; "_")), (($clamped | floor) | tostring)]
        | @tsv
    ' "$motion_eff")"

    # ── 1. Hyprland target: the merged Lua token table (D-02/D-05, Phase
    #    13.1) — ONE generated file carrying BOTH colours and motion as
    #    DATA, not executable config syntax. This is now the SOLE
    #    Hyprland-side motion/colour output: the sibling hyprlang
    #    hyprland-motion.conf emitter that used to write
    #    $motion_enabled/$motion_speed_*/an `animations {}` bezier block
    #    here was retired in 13.1-10 once the operator resolved Task 2's
    #    one-way decision as retire-now (see
    #    13.1-EQUIVALENCE-REPORT.md's "Decision (Task 2)" section). Reuses
    #    this function's already-validated
    #    $speed_semantic/$speed_indicators/$MOTION_JSON
    #    locals via bash's dynamic scoping, same pattern as
    #    theme_engine_render_motion_scss below. ─────────────────────────
    theme_engine_render_hypr_tokens "$out_dir" || return 1

    # ── 2. GTK4 target: :root custom properties. WR-02: emit EVERY declared
    #    easing unconditionally, same as the Hyprland writer above
    #    (`.easings | to_entries[]`) — the two writers must agree on which
    #    easings exist (D-05/one-source-of-truth). Previously this only
    #    emitted an easing actually referenced by a semantic pair, so a
    #    declared-but-unreferenced easing (e.g. motion.json's "linear")
    #    resolved fine from Hyprland's `motion-linear` bezier but produced
    #    an unconditional motion-lint CHECK-A dangling-reference failure
    #    the moment any CSS/QML surface reached for
    #    `var(--motion-easing-linear)`. ───────────────────────────────────
    {
        echo ":root {"
        while IFS=$'\t' read -r token _easing ms _clamped; do
            [[ -z "$token" ]] && continue
            printf '  --motion-duration-%s: %sms;\n' "$token" "$ms"
        done <<< "$resolved"
        jq -r '
            .easings | to_entries[] | select(.value | length == 4) |
            "  --motion-easing-\(.key): cubic-bezier(\(.value | join(", ")));"
        ' "$motion_eff"
        echo "}"
    } > "$out_dir/gtk-4.0-motion.css"

    # ── 3. QML target: plain JSON — contract.sh's existing `json` handler
    #    already works generically, no new format branch needed ──────────
    #
    # Preserve the resolved indicator periods used by the shell and GTK.
    local hypr_ceiling_ms
    hypr_ceiling_ms="$(awk -v s="$MOTION_HYPR_MAX_SPEED" -v d="$MOTION_HYPR_SPEED_DIVISOR_DS" 'BEGIN{printf "%d", s*d}')"
    jq -n --argjson floor "$floor_ms" --argjson ceil "$hypr_ceiling_ms" \
        --arg style "$style" \
        --slurpfile src "$motion_eff" '
        $src[0] as $m
        | $m.durations as $D | $m.easings as $E
        | {
            desktop: $style,
            workspace: $m.workspace,
            window: $m.window,
            shell_steps: $m.shell_steps,
            panel_travel: $m.panel_travel,
            panel_scale: $m.panel_scale,
            motion_enabled: true,
            floor_ms: $floor,
            semantic: ($m.semantic | with_entries(
                .value as $v
                | $D[$v.duration] as $duration
                | (if $duration < $floor then $floor else $duration end | floor) as $clamped
                | .value = {
                    duration_ms: $clamped,
                    easing: $v.easing,
                    bezier: ($E[$v.easing] + [1, 1])
                  }
              )),
            indicators: (($m.indicators // {}) | with_entries(
                .value as $v
                | $v.duration_ms as $duration
                | (if $duration < $floor then $floor else $duration end) as $floored
                | (if $floored > $ceil then $ceil else $floored end | floor) as $clamped
                | .value = {
                    duration_ms: $clamped,
                    easing: $v.easing,
                    bezier: ($E[$v.easing] + [1, 1])
                  }
              ))
          }
    ' > "$out_dir/motion.json" || return 1

    # ── 4. GTK3 target: a sass PARTIAL (leading underscore — D-01/T-13-06).
    #    GTK3 3.24.52 has no CSS custom-property mechanism at all, so unlike
    #    the GTK4 :root writer above (which every GTK4/QML surface can read
    #    live via var()), this fourth target is consumed at COMPILE time by
    #    theme_engine_compile_gtk3_stylesheets (called right after this
    #    function returns, from theme_engine_generate) via `@use "motion" as
    #    m;` with --load-path pointed at this same tmp tree. Called from
    #    inside THIS function (not a separate top-level call site in
    #    generate.sh) specifically so it reuses $resolved/
    #    $floor_ms/$MOTION_JSON already computed above — bash's dynamic
    #    scoping makes every one of those visible here with no re-validation
    #    and no risk of the two writers ever disagreeing about a value.
    theme_engine_render_motion_scss "$out_dir"

    return 0
}

# _hypr_lua_quote_string <raw>
# Quotes a raw string value as a Lua string literal, escaping backslashes
# FIRST (order matters — escaping the quote first would double-escape the
# backslash the quote-escape itself just inserted) and then double-quotes.
# This is the ONLY path any upstream-sourced value may reach
# hyprland-tokens.lua through (T-13.1-01) — never printf/echo a raw value
# straight into Lua source text; unlike hyprlang's `$var = value` (no
# code-execution semantics at all), a .lua file is directly executed.
_hypr_lua_quote_string() {
    local raw="$1"
    raw="${raw//\\/\\\\}"
    raw="${raw//\"/\\\"}"
    printf '"%s"' "$raw"
}

# _hypr_clamp_speed_ms <token> <ms>
# Converts a resolved duration (ms) to Hyprland's `speed` unit
# ($MOTION_HYPR_SPEED_DIVISOR_DS ms per unit) and ceiling-clamps it to
# $MOTION_HYPR_MAX_SPEED before it ever reaches hyprland-tokens.lua —
# `hl.animation()` hard-rejects a speed field above that value (D-09-style
# fix, see $MOTION_HYPR_MAX_SPEED's header comment for the live
# `hyprctl configerrors` observation that found this). Mirrors the floor
# clamp's WARN-never-fail posture: a clamp event logs one line through
# $GENERATE_LOG (same sanitization discipline as every other warning this
# file already emits) and the render still completes.
_hypr_clamp_speed_ms() {
    local token="$1" ms="$2"
    local speed
    speed="$(awk -v ms="$ms" -v d="$MOTION_HYPR_SPEED_DIVISOR_DS" 'BEGIN{printf "%.2f", ms/d}')"
    if awk -v s="$speed" -v max="$MOTION_HYPR_MAX_SPEED" 'BEGIN{exit !(s > max)}'; then
        local warn_msg
        warn_msg="WARN — motion.speed.${token} (${speed}) exceeds Hyprland's ${MOTION_HYPR_MAX_SPEED} animation-speed ceiling; clamped to ${MOTION_HYPR_MAX_SPEED}."
        warn_msg="$(printf '%s' "$warn_msg" | head -c 200 | tr -d '\000-\011\013\014\016-\037')"
        printf '%s\n' "$warn_msg" >> "${GENERATE_LOG:-/dev/null}"
        speed="$MOTION_HYPR_MAX_SPEED"
    fi
    printf '%s' "$speed"
}

# theme_engine_render_hypr_tokens <out_dir>
# Merges the matugen-rendered colour fragment ($out_dir/hyprland-colors.lua,
# written by the additive [templates.hyprland_lua] matugen target into this
# SAME tmp render tree, if present) with the motion resolution
# theme_engine_render_motion_files already computed — the SAME
# $speed_semantic/$speed_indicators/$MOTION_JSON locals
# declared `local` in that function are visible here via bash's dynamic
# scoping, exactly like theme_engine_render_motion_scss below — into ONE
# generated Lua table: $out_dir/hyprland-tokens.lua (D-02/D-05).
#
# D-13's fresh-install corollary: a missing colour fragment (the seed-only
# render path stow.sh uses, where matugen has never run) degrades to an
# EMPTY colors table, not a failure — the motion half is always populated
# regardless, so the file itself is always written and is always valid Lua.
#
# Called from theme_engine_render_motion_files as its sole Hyprland-side
# target (13.1-10: the sibling hyprland-motion.conf hyprlang emitter that
# used to be written first was retired once Task 2's decision resolved
# retire-now). Deletes the consumed colour fragment from the tmp tree
# before returning so it never reaches ~/.local/state/theme/ and never
# needs its own contract.json entry.
theme_engine_render_hypr_tokens() {
    local out_dir="$1"
    local colors_fragment="$out_dir/hyprland-colors.lua"
    local out_file="$out_dir/hyprland-tokens.lua"

    {
        echo "-- Generated by theme-engine; do not edit manually (D-02/D-05)."
        echo "-- colors: matugen's hyprland-colors.lua fragment, merged here by"
        echo "-- theme_engine_render_hypr_tokens (theme-engine/lib/motion.sh)."
        echo "-- motion: the SAME resolution gtk-4.0-motion.css emits —"
        echo "-- the targets can never disagree about which values exist (D-05)."
        echo "return {"
        echo "    colors = {"
        if [[ -f "$colors_fragment" ]]; then
            # Parse the matugen-rendered fragment's `key = "value",` lines
            # and re-emit through the quoting writer above — never trust
            # the fragment's own quoting, re-derive it from the raw string
            # content every time (T-13.1-01).
            local _cline
            while IFS= read -r _cline; do
                if [[ "$_cline" =~ ^[[:space:]]*([A-Za-z_][A-Za-z0-9_]*)[[:space:]]*=[[:space:]]*\"(.*)\",?[[:space:]]*$ ]]; then
                    printf '        %s = %s,\n' "${BASH_REMATCH[1]}" \
                        "$(_hypr_lua_quote_string "${BASH_REMATCH[2]}")"
                fi
            done < "$colors_fragment"
        fi
        echo "    },"
        echo "    motion = {"
        echo "        speed = {"
        # motion.speed.<token> — one entry per $motion_speed_<sem_token>
        # variable (key name = the variable name with the motion_speed_
        # prefix stripped, e.g. $motion_speed_standard -> speed.standard),
        # and one entry per $motion_speed_indicator_<ind_name> variable
        # (key name = indicator_<ind_name>, e.g.
        # $motion_speed_indicator_border_rotate -> speed.indicator_border_rotate).
        # Reuses the SAME awk %.2f conversion and divisor the retired
        # hyprland-motion.conf writer used (13.1-10) — kept identical so
        # this value never silently drifts from what that hyprlang emitter
        # produced while it existed. Ceiling-clamped to
        # $MOTION_HYPR_MAX_SPEED (see that constant's header comment) since
        # this is the only one of the four render targets whose consumer
        # (Hyprland's `hl.animation()`) hard-rejects a speed above 100.00;
        # GTK4/QML/SCSS keep the true unclamped ms value because they have
        # no such ceiling.
        while IFS=$'\t' read -r sem_token sem_ms; do
            [[ -z "$sem_token" ]] && continue
            printf '            %s = %s,\n' "$sem_token" \
                "$(_hypr_clamp_speed_ms "$sem_token" "$sem_ms")"
        done <<< "$speed_semantic"
        while IFS=$'\t' read -r ind_name ind_ms; do
            [[ -z "$ind_name" ]] && continue
            printf '            indicator_%s = %s,\n' "$ind_name" \
                "$(_hypr_clamp_speed_ms "indicator_$ind_name" "$ind_ms")"
        done <<< "$speed_indicators"
        echo "        },"
        echo "        curves = {"
        # motion.curves.<key> — one entry per .easings key in the EFFECTIVE
        # document (base + active style's own overrides), shaped
        # { type = "bezier", points = { {x0,y0}, {x1,y1} } } from the SAME
        # four floats the retired hyprland-motion.conf writer's (13.1-10)
        # `bezier = motion-<key>, x0, y0, x1, y1` line used to emit — structural
        # change (nested points array), not a value change. Bracket-string
        # keys (never bare identifiers) because easing names carry hyphens
        # (e.g. "standard-decelerate"), which is not valid Lua identifier
        # syntax as a bare table key.
        # MULTI-SEGMENT EASINGS ARE SKIPPED HERE, not truncated. Hyprland's
        # hl.curve takes exactly two control points, so an easing carrying
        # more than one cubic segment (Caelestia's MD3 `emphasized`, ten
        # numbers = two segments) has no representation at all. Emitting its
        # first four numbers would silently register a DIFFERENT curve that
        # looks plausible and is wrong, which is the worst possible failure
        # here. Skipped instead: registered_curves then has no entry, and
        # register_hypr_leaf already refuses to emit a leaf whose curve is
        # unregistered. No leaf in any shipped style names one.
        jq -r '
            .easings | to_entries[] | select(.value | length == 4) |
            "            [\"\(.key)\"] = { type = \"bezier\", points = { {\(.value[0]), \(.value[1])}, {\(.value[2]), \(.value[3])} } },"' \
            "$motion_eff"
        echo "        },"
        echo "        hypr_leaves = {"
        jq -r '
            .hypr_leaves | to_entries | sort_by(.key)[]
            | (.value | to_entries | map(select(.key == "curve" or .key == "speed_key" or .key == "style" or .key == "enabled") | "\(.key) = \(.value | @json)") | join(", ")) as $fields
            | "            [\(.key | @json)] = { \($fields) },"
        ' "$motion_eff"
        echo "        },"
        echo "    },"
        echo "}"
    } > "$out_file"

    rm -f "$colors_fragment"

    return 0
}

# theme_engine_render_motion_scss <out_dir>
# Writes $out_dir/_motion.scss — the sass partial GTK3 surfaces consume via
# `@use "motion" as m;` (D-01). Deliberately called from INSIDE
# theme_engine_render_motion_files (see call site above) so it shares that
# function's already-validated $resolved/$floor_ms/$MOTION_JSON
# locals via bash's dynamic scoping — same TSV-driven loop shape as the GTK4
# :root writer immediately above it in this file, same unconditional
# `.easings | to_entries[]` emit so the two writers can never disagree about
# which easings exist (D-05/one-source-of-truth), same duration floor
# clamp on indicator durations as the semantic pairs so `reduced`/`lively`
# reach GTK3 indicators too.
theme_engine_render_motion_scss() {
    local out_dir="$1"

    {
        # $motion-duration-<token> — one per .semantic entry (SCSS
        # identifiers allow hyphens natively, unlike Hyprland's
        # $motion_speed_* variables, so no gsub("-","_") is needed here).
        while IFS=$'\t' read -r token _easing ms _clamped; do
            [[ -z "$token" ]] && continue
            printf '$motion-duration-%s: %sms;\n' "$token" "$ms"
        done <<< "$resolved"

        # $motion-easing-<name> — every declared easing, unconditionally.
        jq -r '
            .easings | to_entries[] | select(.value | length == 4) |
            "$motion-easing-\(.key): cubic-bezier(\(.value | join(", ")));"
        ' "$motion_eff"

        # $motion-indicator-<name>-duration / -easing — one pair per
        # .indicators entry, clamped to the same duration floor as
        # the semantic pairs above.
        jq -r --argjson floor "$floor_ms" '
            .easings as $E
            | (.indicators // {}) | to_entries[]
            | .key as $k | .value as $v
            | $v.duration_ms as $duration
            | (if $duration < $floor then $floor else $duration end | floor) as $clamped
            | ($E[$v.easing] | join(", ")) as $bez
            | "$motion-indicator-\($k)-duration: \($clamped)ms;\n$motion-indicator-\($k)-easing: cubic-bezier(\($bez));"
        ' "$motion_eff"
    } > "$out_dir/_motion.scss"

    return 0
}

# GTK3_SCSS_TARGETS — "<abs-source-path>:<output-name>" pairs consumed by
# theme_engine_compile_gtk3_stylesheets below (D-01/D-04). An array rather
# than inline invocations so a future stylesheet family can append rows
# without restructuring that function (D-18 soak-integrity note: this file
# also emits the Hyprland motion target the 13-01 soak measures, and this
# array is the only thing that plan changes in it). Seeded with exactly one
# row in 13-02; a six-row bar-layout family that briefly lived here was
# retired along with the surface that owned it.
GTK3_SCSS_TARGETS=(
)

# theme_engine_compile_gtk3_stylesheets <tmp_dir>
# Compiles every GTK3_SCSS_TARGETS row's repo-authored .scss into the SAME
# tmp render tree theme_engine_render_motion_files just wrote
# $tmp$STATE_DIR/_motion.scss into (D-34: sass runs inside
# theme_engine_generate, before commit.sh's atomic promote, so a failed
# compile leaves the live state dir byte-unchanged). --load-path points at
# $tmp$STATE_DIR specifically — never the live state dir — so a compile
# always resolves against the partial THIS SAME run rendered, never a
# stale one. Returns non-zero on the first failing compile; sass's stderr
# is captured into GENERATE_LOG using the exact discipline generate.sh
# already applies to matugen's stderr (T-13-08) — theme-apply's existing
# head -c 200 | tr -d sanitization pass is what keeps it out of a
# notification unsanitised, not this function.
#
# Three details are non-negotiable (T-13-06/WLOG-01, verified directly on
# this machine — see 13-02-PLAN.md Task 2):
#   --no-charset     a bare invocation emits a charset at-rule as line 1;
#                     GTK3's CssProvider then discards the ENTIRE
#                     stylesheet, not just that line, and does so silently.
#   --no-source-map  suppresses a sourceMappingURL comment and a stray
#                     .map file that would otherwise land in the state dir
#                     on every compile and break the contract manifest.
#   --load-path       must be $tmp$STATE_DIR (the tmp tree), never the live
#                     state dir.
theme_engine_compile_gtk3_stylesheets() {
    local tmp="$1"
    local out_dir="$tmp$STATE_DIR"
    mkdir -p "$out_dir"

    local row src out
    for row in "${GTK3_SCSS_TARGETS[@]}"; do
        src="${row%%:*}"
        out="${row##*:}"

        if [[ ! -f "$src" ]]; then
            echo "motion.sh: GTK3 sass source not found: $src" >&2
            return 1
        fi

        if ! sass --no-charset --no-source-map --load-path="$out_dir" \
                "$src" "$out_dir/$out" 2>>"${GENERATE_LOG:-/dev/null}"; then
            echo "motion.sh: sass compile failed for $src -> $out (see ${GENERATE_LOG:-stderr} for the compiler's diagnostic)" >&2
            return 1
        fi
    done

    return 0
}
