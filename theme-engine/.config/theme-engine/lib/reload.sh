#!/usr/bin/env bash
# Reload only consumers of changed files. Resume also initializes a new session.

theme_engine_cursor_reload() {
    [[ -r "$STATE_DIR/cursor.env" ]] || return 0
    source "$STATE_DIR/cursor.env"
    if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
        hyprctl setcursor "$HYPRCURSOR_THEME" "$HYPRCURSOR_SIZE" >/dev/null || return 1
    fi
    gsettings set org.gnome.desktop.interface cursor-theme "$XCURSOR_THEME" || true
    gsettings set org.gnome.desktop.interface cursor-size "$XCURSOR_SIZE" || true
    if [[ -n "${DISPLAY:-}" ]] && command -v xrdb >/dev/null; then
        printf 'Xcursor.theme: %s\nXcursor.size: %s\n' "$XCURSOR_THEME" "$XCURSOR_SIZE" | xrdb -merge - || true
    fi
    dbus-update-activation-environment --systemd XCURSOR_THEME XCURSOR_SIZE HYPRCURSOR_THEME HYPRCURSOR_SIZE 2>/dev/null || true
}

theme_engine_reload_widgets() {
    local qt_style
    if [[ $(jq -r '.style // "atlas"' "$STATE_DIR/appearance.json") == pixel ]]; then
        qt_style=kvantum
    elif jq -e '.restoreWidgets' "$STATE_DIR/appearance.json" >/dev/null; then
        qt_style=$(jq -r '.qtEnvBefore // ""' "$STATE_DIR/appearance.json")
    else
        return 0
    fi
    dbus-update-activation-environment "QT_STYLE_OVERRIDE=$qt_style" || true
    if [[ -n "$qt_style" ]]; then
        systemctl --user set-environment "QT_STYLE_OVERRIDE=$qt_style" || true
    else
        systemctl --user unset-environment QT_STYLE_OVERRIDE || true
    fi
}

theme_engine_reload_buttons() {
    local app="$STATE_DIR/appearance.json" schema=org.gnome.desktop.wm.preferences layout
    if jq -e 'has("buttonLayoutBefore")' "$app" >/dev/null; then
        gsettings set "$schema" button-layout 'close,minimize,maximize:' || true
    elif jq -e 'has("restoreButtonLayout")' "$app" >/dev/null; then
        if jq -e '.restoreButtonLayout == null' "$app" >/dev/null; then
            gsettings reset "$schema" button-layout || true
        else
            layout=$(jq -r '.restoreButtonLayout' "$app")
            gsettings set "$schema" button-layout "$layout" || true
        fi
    fi
}

theme_engine_reload_sound() {
    local sound_theme
    sound_theme=$(jq -r '.sound' "$STATE_DIR/appearance.json")
    if [[ "$sound_theme" == pixel || "$sound_theme" == windows || "$sound_theme" == macos ]]; then
        [[ "$sound_theme" == pixel ]] && sound_theme=pixel-quest || sound_theme="atlas-$sound_theme"
        gsettings set org.gnome.desktop.sound theme-name "$sound_theme" || true
    elif jq -e 'has("restoreSystemSound")' "$STATE_DIR/appearance.json" >/dev/null; then
        local previous_sound
        previous_sound=$(jq -r '.restoreSystemSound // ""' "$STATE_DIR/appearance.json")
        if [[ -n "$previous_sound" ]]; then
            gsettings set org.gnome.desktop.sound theme-name "$previous_sound" || true
        else
            gsettings reset org.gnome.desktop.sound theme-name || true
        fi
    fi
}

theme_engine_changed() {
    [[ "${THEME_RELOAD_ALL:-0}" == 1 ]] && return 0
    local file
    for file; do
        if grep -Fxq "$STATE_DIR/$file" "$changed_files"; then return 0; fi
    done
    return 1
}

theme_engine_reload() {
    local changed_files="$1"
    [[ -n "${WAYLAND_DISPLAY:-}${DBUS_SESSION_BUS_ADDRESS:-}" ]] || return 0
    [[ -s "$STATE_DIR/appearance.json" ]] || return 0

    # Run the required compositor operations before best-effort session updates.
    if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] &&
        theme_engine_changed hyprland-tokens.lua cursor.env; then
        hyprctl reload >/dev/null || return 1
        if [[ -x "$HOME/.config/hypr/scripts/frost.sh" ]]; then
            "$HOME/.config/hypr/scripts/frost.sh" apply >/dev/null 2>&1 || true
        fi
        "$HOME/.config/hypr/scripts/bar-visibility.sh" reassert 2>/dev/null || true
    fi
    if [[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ]] &&
        { theme_engine_changed mango-motion.conf mango-cursor.conf ||
          grep -Fxq "${STATE_DIR%/*}/atlas-shell/mango-layout.conf" "$changed_files"; }; then
        mmsg dispatch reload_config >/dev/null || return 1
    fi
    if theme_engine_changed cursor.env; then theme_engine_cursor_reload || return 1; fi

    if [[ "${THEME_RELOAD_ALL:-0}" == 1 || -n "${theme_widget_changed:-}" ]]; then
        theme_engine_reload_widgets
    fi
    if [[ "${THEME_RELOAD_ALL:-0}" == 1 || -n "${theme_sound_changed:-}" ]]; then
        theme_engine_reload_sound
    fi

    if theme_engine_changed appearance.json; then theme_engine_reload_buttons; fi
    if theme_engine_changed palette.json motion.json ui-font mono-font && [[ -x "$HOME/.local/bin/atlas-kando" ]]; then
        "$HOME/.local/bin/atlas-kando" sync || echo "Kando appearance update failed" >&2
    fi
    if theme_engine_changed kitty.conf kitty-font.conf; then
        python3 "$LIB_DIR/reload-kitty.py" || true
    fi
    if theme_engine_changed nvim.lua; then
        local socket
        for socket in "${XDG_RUNTIME_DIR:-/run/user/$UID}"/nvim.*; do
            [[ -S "$socket" ]] || continue
            timeout 1 nvim --server "$socket" --remote-expr "execute('colorscheme rice')" >/dev/null 2>&1 || true
        done
    fi
    if theme_engine_changed mode ui-font mono-font gtk-3.0-colors.css gtk-4.0-colors.css gtk-4.0-motion.css thunar.css; then
        theme_engine_gtk_reload
    elif theme_engine_changed gtk-4.0-settings.ini; then
        theme_engine_apply_icon_theme
    fi
    if theme_engine_changed zen-userchrome.css fonts.conf ui-font mono-font && pgrep -u "$UID" -x zen-bin >/dev/null; then
        timeout 4 notify-send -a "Zen Browser" "Theme Updated" "Restart Zen to apply the new theme" -i web-browser -t 3000 2>/dev/null || true
    fi
    return 0
}
