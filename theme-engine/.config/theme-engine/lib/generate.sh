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

# UTIL-05/D-19: font is a theme-orthogonal state axis (same shape as
# wallpaper.sh's last-wallpaper/ precedent) — lib/font.sh owns its own
# render path (kitty-font.conf) and the read helper this file's own
# theme_engine_render_gtk_settings uses for gtk-font-name below.
# shellcheck source=lib/font.sh
source "$LIB_DIR/font.sh"

# TOKEN-03/D-01: motion is the THIRD theme-orthogonal state axis (after
# icon-theme and font-choice) — lib/motion.sh owns its own render path
# (motion.json, gtk-4.0-motion.css, hyprland-tokens.lua) and its own
# render-time validation pass (D-02(a)/D-09), same call-site shape as
# font.sh directly above. (13.1-10: the sibling hyprland-motion.conf
# hyprlang fragment this comment used to also name was retired.)
# shellcheck source=lib/motion.sh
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

    # Starship reads a single config file. Assemble it before committing so
    # each prompt sees the complete configuration from one theme render.
    {
        cat "$HOME/.config/starship_base.toml" &&
            printf '\n' &&
            cat "$tmp$STATE_DIR/starship.toml"
    } > "$tmp$STATE_DIR/starship-prompt.toml" 2>>"$GENERATE_LOG" || return 1

    theme_engine_render_gtk_settings "$mode" "$tmp"

    # UTIL-05/D-19: font-choice is re-rendered on EVERY run regardless of
    # which theme/mode is active (independent axis, same call-site shape as
    # the gtk-settings render right above it).
    theme_engine_render_font_files "$tmp"

    # TOKEN-03/D-01: motion is the third theme-orthogonal axis, re-rendered
    # on EVERY run regardless of which theme/mode is active — same shape as
    # the font-choice render right above it. Its return is propagated (not
    # swallowed): a failed motion render must fail the whole generate step,
    # since the emitted hyprland-tokens.lua table is one Hyprland's
    # `require()` will load, and theme-apply already routes a non-zero
    # return here into .last-render-error.log while leaving the desktop
    # unchanged.
    theme_engine_render_motion_files "$tmp" || return 1
    local motion_style
    motion_style=$(jq -er '.motion_style' "$tmp$STATE_DIR/motion.json") || return 1
    cat "$LIB_DIR/../niri-motion/$motion_style.kdl" >> "$tmp$STATE_DIR/niri.kdl" || return 1

    cp "$LIB_DIR/../mango-motion/$motion_style.conf" "$tmp$STATE_DIR/mango-motion.conf" || return 1
    cp "$LIB_DIR/../umbriel-motion/$motion_style.toml" "$tmp$STATE_DIR/umbriel-motion.toml" || return 1

    # TOKEN-03/D-01/D-34: sass precompile of GTK3-consumed stylesheets — a
    # fourth sibling writer, same shape and same propagated-never-swallowed
    # discipline as motion_files right above it. Runs INSIDE
    # theme_engine_generate, against the tmp tree, so a failed compile
    # commits nothing and the atomic render-then-commit invariant holds
    # unchanged (commit.sh only runs after this whole function returns 0).
    # Must run AFTER theme_engine_render_motion_files: it consumes the
    # _motion.scss partial that call just wrote into this same tmp tree.
    theme_engine_compile_gtk3_stylesheets "$tmp" || return 1

    return 0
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

    # D-19/UTIL-04/Pitfall 6: icon-theme is a theme-orthogonal state axis,
    # not a mode-derived value — read it here (same function that owns every
    # other GTK-signal write) so a later theme switch never silently reverts
    # a user's icon-theme pick back to the old hardcoded "Adwaita" literal.
    # commit.sh excludes this state file from its rsync --delete so it
    # survives every switch (D-19 pattern, same shape as last-wallpaper/).
    local icon_theme
    icon_theme="$(cat "$HOME/.local/state/theme/icon-theme" 2>/dev/null || echo Adwaita)"

    # UTIL-05/D-19/Pitfall 6: font is a second theme-orthogonal state axis,
    # same discipline as icon_theme directly above — read here (this SAME
    # function that owns every other GTK-signal write) so a later theme
    # switch never silently reverts a user's font pick back to the old
    # hardcoded "FiraCode Nerd Font 11" literal. lib/font.sh's read helper
    # (backed by ~/.local/state/theme/font-choice) is the single source of
    # truth for the default fallback value.
    local font_name
    font_name="$(theme_engine_read_font)"

    local out_dir="$tmp$STATE_DIR"
    mkdir -p "$out_dir"

    # gtk-3.0: mode-driven lines first, then the three remaining static
    # lines copied verbatim from the current stowed file (D-07: cursor/font
    # untouched by mode).
    # D-32 (Phase 17 plan 05, option-c): cursor theme moved from
    # Bibata-Modern-Classic to BreezeX-RosePine-Linux — the real installed
    # directory name of the `rose-pine-cursor` AUR package (NOT the
    # package name itself, confirmed by reading its PKGBUILD's package()
    # function and verified present on disk before this edit landed). This
    # is the XCursor-format half of the same BreezeX-remixed-to-Rose-Pine
    # shape family as `rose-pine-hyprcursor` (see that package's own
    # manifest.hl description) — the two are deliberately paired so every
    # consumer, XCursor or hyprcursor, renders the same shapes and colors.
    printf '[Settings]\ngtk-application-prefer-dark-theme=%s\ngtk-theme-name=%s\ngtk-icon-theme-name=%s\ngtk-cursor-theme-name=BreezeX-RosePine-Linux\ngtk-cursor-theme-size=24\ngtk-font-name=%s 11\n' \
        "$dark_theme_flag" "$gtk3_theme_name" "$icon_theme" "$font_name" > "$out_dir/gtk-3.0-settings.ini"

    # gtk-4.0: same key set minus gtk-theme-name (GTK4 does not use it,
    # matching the current stowed gtk-4.0/settings.ini).
    printf '[Settings]\ngtk-application-prefer-dark-theme=%s\ngtk-icon-theme-name=%s\ngtk-cursor-theme-name=BreezeX-RosePine-Linux\ngtk-cursor-theme-size=24\ngtk-font-name=%s 11\n' \
        "$dark_theme_flag" "$icon_theme" "$font_name" > "$out_dir/gtk-4.0-settings.ini"
}
