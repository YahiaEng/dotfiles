#!/usr/bin/env bash
# Application font outputs use the profile already resolved for this render.

theme_engine_render_font_files() {
    local out_dir="$1$STATE_DIR"
    local ui serif mono kitty_size ui_xml serif_xml mono_xml font_dir font_dir_xml
    ui=$(jq -er '.profile.fonts.body // .profile.fonts.ui' "$out_dir/appearance.json") || return 1
    serif=$(jq -er '.profile.fonts.heading' "$out_dir/appearance.json") || return 1
    mono=$(jq -er '.profile.fonts.mono' "$out_dir/appearance.json") || return 1
    kitty_size=$(jq -r '.profile.fonts.kittySize // empty' "$out_dir/appearance.json") || return 1
    ui_xml=$(jq -nr --arg value "$ui" '$value | @html')
    serif_xml=$(jq -nr --arg value "$serif" '$value | @html')
    mono_xml=$(jq -nr --arg value "$mono" '$value | @html')
    font_dir=$(jq -r '.profile.fontAssets.heading // empty' "$out_dir/appearance.json")
    font_dir_xml=
    if [[ -n "$font_dir" ]]; then
        font_dir_xml=$(jq -nr --arg value "${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/assets/${font_dir%/*}" '$value | @html')
        font_dir_xml="  <dir>$font_dir_xml</dir>"
    fi

    printf 'font_family      %s\nbold_font        auto\nitalic_font      auto\nbold_italic_font auto\n' \
        "$mono" > "$out_dir/kitty-font.conf" || return 1
    if [[ -n "$kitty_size" ]]; then
        printf 'font_size        %s\n' "$kitty_size" >> "$out_dir/kitty-font.conf" || return 1
    fi
    printf '%s\n' "$ui" > "$out_dir/ui-font" || return 1
    printf '%s\n' "$mono" > "$out_dir/mono-font" || return 1
    cat > "$out_dir/fonts.conf" <<XML
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
$font_dir_xml
  <match target="pattern"><test name="family" qual="first"><string>system-ui</string></test><edit name="family" mode="prepend" binding="strong"><string>$ui_xml</string></edit></match>
  <match target="pattern"><test name="family" qual="first"><string>sans-serif</string></test><edit name="family" mode="prepend" binding="strong"><string>$ui_xml</string></edit></match>
  <match target="pattern"><test name="family" qual="first"><string>serif</string></test><edit name="family" mode="prepend" binding="strong"><string>$serif_xml</string></edit></match>
  <match target="pattern"><test name="family" qual="first"><string>monospace</string></test><edit name="family" mode="prepend" binding="strong"><string>$mono_xml</string></edit></match>
</fontconfig>
XML
}
