#!/usr/bin/env bash
# theme-engine/lib/generate.sh — render step (D-03/D-14)
#
# Renders EITHER a static preset (matugen json) OR the wallpaper-driven
# Material You palette (matugen image) through the SAME matugen templates
# into a fresh temp prefix. Both branches use the same config.toml — parity
# by construction (D-03). Nothing here touches the live desktop; commit.sh
# only runs after this succeeds (D-14 atomic render-then-commit).

MATUGEN_CFG="$HOME/.config/matugen/config.toml"
# D-19-45: engine-owned active-wallpaper pointer — moved OUT of the
# stow-managed Wallpapers directory into ~/.local/state/theme/, the same
# literal lib/wallpaper.sh's own CURRENT_WALLPAPER_LINK now targets.
# Independently declared (not sourced) — theme-parity sources this file
# without wallpaper.sh, so this constant must stand on its own, matching
# this repo's existing same-value-not-shared-source convention.
WALLPAPER_LINK="$HOME/.local/state/theme/current.jpg"
# WR-04: report-only callers (theme-parity) must not truncate the LIVE
# error log — it may hold the diagnosis of a real theme-apply failure.
# They can redirect renders elsewhere via THEME_ENGINE_RENDER_LOG, set
# before sourcing this file. Default (theme-apply path) is unchanged.
GENERATE_LOG="${THEME_ENGINE_RENDER_LOG:-$HOME/.local/state/theme/.last-render-error.log}"

# THM-01: mode.sh is the single source of truth for light/dark
# classification. LIB_DIR is defined by every caller (theme-apply,
# theme-parity) before sourcing this file.
# shellcheck source=lib/mode.sh
source "$LIB_DIR/mode.sh"

# lib/font.sh resolves the desktop faces or Atlas's saved font choice.
# GTK and Kitty consume the same resolved profile.
# shellcheck source=lib/font.sh
source "$LIB_DIR/font.sh"

# Render desktop motion with the rest of the appearance.
source "$LIB_DIR/motion.sh"

# ROLE-01: derived-role fractions for the M3 tonal-surface ladder.
#
# Every number below was SOLVED, not chosen: each ladder role was expressed as
# a per-channel linear blend of `surface` toward `on_surface` and the scalar
# fitted across 3 unrelated matugen source colours x 2 modes. Channel spread
# came out mostly under 0.007, i.e. the relationship really is one scalar per
# role. Reconstructing matugen's own output from these fractions lands within
# 9/255 worst-case, under 4/255 typically — the residual is because matugen
# blends in HCT (chroma-preserving) while this is an sRGB blend, worst on warm
# light palettes. That is fine here: this path only ever runs for hand-authored
# static presets, which have no matugen ground truth to be wrong against.
#
# outline_variant is the same shape against a different pair: a blend of
# `outline` toward `surface` at t≈0.60 (measured range 0.590–0.613).
# scrim and shadow measured as #000000 in every mode of every palette.
#
# theme_engine_augment_palette <name> <palette_json> <tmp_dir>
# Echoes the path of an augmented palette carrying the derived roles. On any
# failure it echoes the ORIGINAL palette path and returns 0 — a preset that
# cannot be augmented must still render exactly as it does today rather than
# failing the whole theme switch (same best-effort discipline as mode.sh).
theme_engine_augment_palette() {
    local name="$1" palette="$2" tmp="$3"

    if ! command -v python3 >/dev/null 2>&1; then
        printf '%s\n' "$palette"
        return 0
    fi

    local mode out
    mode="$(theme_engine_detect_mode "$name")"
    out="$tmp/augmented-palette.json"
    mkdir -p "$tmp"

    if python3 - "$palette" "$mode" "$out" <<'PYEOF' 2>>"$GENERATE_LOG"
import json, sys

src, mode, dst = sys.argv[1], sys.argv[2], sys.argv[3]

# t = fraction of the way from surface to on_surface, per M3 role.
LADDER = {
    "dark":  {"surface_container_lowest": -0.0274, "surface_container_low": 0.0392,
              "surface_container": 0.0591, "surface_container_high": 0.1084,
              "surface_container_highest": 0.1605, "surface_dim": 0.0,
              "surface_bright": 0.1819},
    "light": {"surface_container_lowest": -0.0271, "surface_container_low": 0.0255,
              "surface_container": 0.0521, "surface_container_high": 0.0771,
              "surface_container_highest": 0.1032, "surface_dim": 0.1422,
              "surface_bright": 0.0},
}
OUTLINE_VARIANT_T = 0.60

def read(colors, key):
    try:
        return colors[key]["default"]["color"]
    except (KeyError, TypeError):
        return None

def to_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))

def blend(a, b, t):
    return "#%02x%02x%02x" % tuple(
        max(0, min(255, round(x + t * (y - x)))) for x, y in zip(a, b)
    )

data = json.load(open(src))
colors = data.get("colors", {})

surface = read(colors, "surface")
on_surface = read(colors, "on_surface")
outline = read(colors, "outline")
if not (surface and on_surface):
    raise SystemExit("augment: palette missing surface/on_surface")

s, o = to_rgb(surface), to_rgb(on_surface)

derived = {}
for role, t in LADDER[mode if mode in LADDER else "dark"].items():
    derived[role] = blend(s, o, t)
if outline:
    derived["outline_variant"] = blend(to_rgb(outline), s, OUTLINE_VARIANT_T)
derived["scrim"] = "#000000"
derived["shadow"] = "#000000"

# Never overwrite a role the preset author supplied explicitly.
for role, value in derived.items():
    colors.setdefault(role, {"default": {"color": value}})

data["colors"] = colors
json.dump(data, open(dst, "w"), indent=2)
PYEOF
    then
        printf '%s\n' "$out"
    else
        printf '%s\n' "$palette"
    fi
    return 0
}

# Run the same palette derivation for the full theme and the shell preview.
theme_engine_render_palette() {
    local name="$1"
    local tmp="$2"
    local config="$3"

    mkdir -p "$(dirname "$GENERATE_LOG")"

    if [[ "$name" == "materialyou" || "$name" == "materialyou-light" ]]; then
        local wallpaper
        wallpaper=$(readlink -f "$WALLPAPER_LINK" 2>/dev/null || echo "$WALLPAPER_LINK")

        if [[ ! -f "$wallpaper" ]]; then
            echo "No wallpaper found. Use the wallpaper picker first." > "$GENERATE_LOG"
            return 1
        fi

        # D-05: materialyou-light is an explicit user choice — matugen's -m
        # flag genuinely changes the M3 tonal-palette derivation for the
        # image branch (verified empirically, RESEARCH Pattern 2). materialyou
        # stays implicitly dark, matching the pre-existing default behavior.
        local mode_flag="dark"
        [[ "$name" == "materialyou-light" ]] && mode_flag="light"

        if ! matugen image "$wallpaper" --source-color-index 0 -m "$mode_flag" \
                -c "$config" -p "$tmp" 2>"$GENERATE_LOG"; then
            return 1
        fi
    else
        local palette="$PALETTES_DIR/$name.json"
        # Keep the existing wallpaper collection and saved palette selection.
        local plan="${ATLAS_APPEARANCE_PLAN:-$HOME/.local/state/theme/appearance.json}"
        if [[ "$name" == catppuccin-latte && -r "$plan" ]] && jq -e '.desktop == "macos"' "$plan" >/dev/null; then
            palette="$LIB_DIR/macos-light.json"
        fi

        # ROLE-01: static presets carry 24 hand-authored colour keys and have
        # no M3 tonal-surface ladder. matugen does NOT synthesize the missing
        # roles from a partial palette — probed role-by-role against
        # catppuccin.json with `surface` as a positive control, every ladder
        # role answers "Value does not exist in the context". So the roles are
        # derived here and handed to matugen as an augmented palette, keeping
        # the preset files hand-authored at 24 keys and giving any future
        # preset the new roles for free. The dynamic branch above needs none
        # of this — matugen computes the full set from the image itself.
        local augmented
        augmented="$(theme_engine_augment_palette "$name" "$palette" "$tmp")" || return 1

        # RESEARCH Pitfall 1: matugen's -m flag is a verified no-op when
        # every color key already has a literal hex value — never add it
        # here. Mode for static presets is a wholly separate computation
        # (theme_engine_detect_mode), decoupled from matugen entirely.
        if ! matugen json "$augmented" -c "$config" -p "$tmp" 2>"$GENERATE_LOG"; then
            return 1
        fi
    fi
}

# Thunar can paint the accent itself over its file-view panel, at half
# opacity when unfocused. Prefer the palette's paired foreground and fall
# back to the higher-contrast neutral if the pair is below 4.5:1.
theme_engine_thunar_selection_colors() {
    local out_dir="$1"
    python3 - "$out_dir/palette.json" >>"$out_dir/thunar.css" 2>>"$GENERATE_LOG" <<'PYEOF'
import json
import sys

with open(sys.argv[1]) as source:
    palette = json.load(source)

def rgb(color):
    return tuple(int(color[i:i + 2], 16) / 255 for i in (1, 3, 5))

def luminance(color):
    linear = (c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in color)
    return sum(c * weight for c, weight in zip(linear, (0.2126, 0.7152, 0.0722)))

def foreground(background):
    bg = luminance(background)
    fg = luminance(rgb(palette["onPrimary"]))
    dark, light = sorted((bg, fg))
    if (light + 0.05) / (dark + 0.05) >= 4.5:
        return palette["onPrimary"]
    return "#000000" if (bg + 0.05) / 0.05 >= 1.05 / (bg + 0.05) else "#ffffff"

accent = rgb(palette["primary"])
unfocused = tuple((a + b) / 2 for a, b in zip(accent, rgb(palette["surfaceVariant"])))
print(f"\n@define-color thunar_selection_fg_color {foreground(accent)};")
print(f"@define-color thunar_backdrop_selection_fg_color {foreground(unfocused)};")
PYEOF
}

# Render a complete theme under a temporary prefix before it is committed.
theme_engine_generate() {
    local name="$1"
    local tmp="$2"

    theme_engine_render_palette "$name" "$tmp" "$MATUGEN_CFG" || return 1
    theme_engine_thunar_selection_colors "$tmp$STATE_DIR" || return 1
    jq -er '
        [.primary, .outline, .surface]
        | if all(test("^#[0-9a-fA-F]{6}$")) then
            "layout {\n    border {\n        active-color \"\(.[0])\"\n        inactive-color \"\(.[1])\"\n    }\n}\n"
            + "overview { backdrop-color \"\(.[2])\"; }"
          else error("invalid Niri palette color") end
    ' "$tmp$STATE_DIR/palette.json" > "$tmp$STATE_DIR/niri.kdl" 2>>"$GENERATE_LOG" || return 1

    # THM-01: mode resolves during render, before commit, so a failed
    # render never reaches this point and the desktop stays on the old
    # mode until a successful switch (atomic render-then-commit invariant).
    local mode
    mode="$(theme_engine_detect_mode "$name")"

    mkdir -p "$tmp$STATE_DIR"
    printf '%s\n' "$mode" > "$tmp$STATE_DIR/mode"

    "$LIB_DIR/../atlas-cursor" stage "$tmp$STATE_DIR" || return 1
    python3 "$LIB_DIR/appearance.py" stage-selection "$tmp$STATE_DIR" || return 1
    theme_engine_render_gtk_settings "$mode" "$tmp" || return 1

    # UTIL-05/D-19: font-choice is re-rendered on EVERY run regardless of
    # which theme/mode is active (independent axis, same call-site shape as
    # the gtk-settings render right above it).
    theme_engine_render_font_files "$tmp" || return 1

    theme_engine_render_motion_files "$tmp" || return 1
    python3 "$LIB_DIR/workspace-motion.py" "$tmp$STATE_DIR" || return 1

    # TOKEN-03/D-01/D-34: sass precompile of GTK3-consumed stylesheets — a
    # fourth sibling writer, same shape and same propagated-never-swallowed
    # discipline as motion_files right above it. Runs INSIDE
    # theme_engine_generate, against the tmp tree, so a failed compile
    # commits nothing and the atomic render-then-commit invariant holds
    # unchanged (commit.sh only runs after this whole function returns 0).
    # Must run AFTER theme_engine_render_motion_files: it consumes the
    # _motion.scss partial that call just wrote into this same tmp tree.
    theme_engine_compile_gtk3_stylesheets "$tmp" || return 1
    python3 "$LIB_DIR/appearance.py" stage "$tmp$STATE_DIR" || return 1
    python3 "$LIB_DIR/foot-appearance.py" "$tmp$STATE_DIR" || return 1
    python3 "$LIB_DIR/luciole_theme.py" "$tmp$STATE_DIR" || return 1

    return 0
}

# Reuse committed palette and motion outputs for independent preference edits.
theme_engine_generate_preferences() {
    local tmp="$1" request="$2"
    local output="$tmp$STATE_DIR"
    cp -p "$STATE_DIR/"{mode,palette.json,motion.json,cursor.json} "$output/" || return 1
    python3 "$LIB_DIR/appearance.py" stage-selection "$output" || return 1
    if [[ "$request" == --current || "$request" == --cursor ]]; then
        "$LIB_DIR/../atlas-cursor" stage "$output" || return 1
    fi
    theme_engine_render_gtk_settings "$(cat "$output/mode")" "$tmp" || return 1
    theme_engine_render_font_files "$tmp" || return 1
    python3 "$LIB_DIR/appearance.py" stage-editor-fonts "$output" || return 1
    python3 "$LIB_DIR/foot-appearance.py" "$output" "$STATE_DIR" || return 1
    if [[ "$request" == --current ]]; then
        python3 "$LIB_DIR/luciole_theme.py" "$output" || return 1
    fi
}

# theme_engine_render_gtk_settings <mode> <tmp_dir>
# Renders both gtk-3.0/settings.ini and gtk-4.0/settings.ini into the tmp
# render tree (D-07/D-08). Shell-side printf, not a matugen template — mode
# is a computed engine value (theme_engine_detect_mode), and matugen has no
# mode-conditional templating (RESEARCH Open Question 3). Keeps GTK-signal
# content in engine shell code, same place gtk.sh already owns every other
# GTK-signal write.
theme_engine_render_gtk_settings() {
    local mode="$1"
    local tmp="$2"

    local dark_theme_flag="1"
    local gtk3_theme_name="adw-gtk3-dark"
    if [[ "$mode" == "light" ]]; then
        dark_theme_flag="0"
        gtk3_theme_name="adw-gtk3"
    fi

    # Explicit icon picks survive theme changes. Atlas-Desktop follows the
    # desktop style being staged, including when the palette stays the same.
    local icon_theme desktop
    icon_theme="$(cat "$STATE_DIR/icon-theme" 2>/dev/null || echo Atlas-Desktop)"
    if [[ "$icon_theme" == Atlas-Desktop ]]; then
        desktop=$(jq -r '.desktop // "atlas"' "${ATLAS_APPEARANCE_PLAN:-$STATE_DIR/appearance.json}" 2>/dev/null || echo atlas)
        icon_theme="Atlas-Files-$desktop"
    fi

    local out_dir="$tmp$STATE_DIR"
    local font_name font_size
    font_name=$(jq -er '.profile.fonts.body // .profile.fonts.ui' "$out_dir/appearance.json") || return 1
    font_size=$(jq -er '.profile.fonts.gtkSize // 11' "$out_dir/appearance.json") || return 1

    local cursor_theme cursor_size
    cursor_theme=$(jq -er .theme "$out_dir/cursor.json") || return 1
    cursor_size=$(jq -er .size "$out_dir/cursor.json") || return 1
    printf '[Settings]\ngtk-application-prefer-dark-theme=%s\ngtk-theme-name=%s\ngtk-icon-theme-name=%s\ngtk-cursor-theme-name=%s\ngtk-cursor-theme-size=%s\ngtk-font-name=%s %s\n' \
        "$dark_theme_flag" "$gtk3_theme_name" "$icon_theme" "$cursor_theme" "$cursor_size" "$font_name" "$font_size" > "$out_dir/gtk-3.0-settings.ini"

    # gtk-4.0: same key set minus gtk-theme-name (GTK4 does not use it,
    # matching the current stowed gtk-4.0/settings.ini).
    printf '[Settings]\ngtk-application-prefer-dark-theme=%s\ngtk-icon-theme-name=%s\ngtk-cursor-theme-name=%s\ngtk-cursor-theme-size=%s\ngtk-font-name=%s %s\n' \
        "$dark_theme_flag" "$icon_theme" "$cursor_theme" "$cursor_size" "$font_name" "$font_size" > "$out_dir/gtk-4.0-settings.ini"
    if jq -e '.desktop == "macos"' "$out_dir/appearance.json" >/dev/null; then
        for ini in "$out_dir"/gtk-{3,4}.0-settings.ini; do
            printf 'gtk-decoration-layout=close,minimize,maximize:\n' >> "$ini"
        done
    fi
    local sound_profile
    if [[ -n "${ATLAS_APPEARANCE_PLAN:-}" ]]; then
        sound_profile=$(jq -r .sound "$ATLAS_APPEARANCE_PLAN") || return 1
    elif [[ -f "$STATE_DIR/appearance.json" ]]; then
        sound_profile=$(jq -r '.sound // ""' "$STATE_DIR/appearance.json") || return 1
    else
        sound_profile=""
    fi
    if [[ "$sound_profile" == pixel || "$sound_profile" == windows || "$sound_profile" == macos ]]; then
        local sound_theme="atlas-$sound_profile"
        [[ "$sound_profile" != pixel ]] || sound_theme=pixel-quest
        for ini in "$out_dir"/gtk-{3,4}.0-settings.ini; do printf 'gtk-sound-theme-name=%s\n' "$sound_theme" >> "$ini"; done
    fi

}
