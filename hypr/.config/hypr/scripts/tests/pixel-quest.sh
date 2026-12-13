#!/usr/bin/env bash
# Run the normal Stow and theme-apply paths without a desktop session.
set -euo pipefail
repo=$(cd "$(dirname "$(realpath "$0")")/../../../../.." && pwd)
sandbox=$(mktemp -d "${TMPDIR:-/tmp}/pixel-quest.XXXXXXXX")
trap 'rm -rf "$sandbox"' EXIT
export HOME="$sandbox/home" TMPDIR="$sandbox/tmp"
unset WAYLAND_DISPLAY DISPLAY DBUS_SESSION_BUS_ADDRESS ATLAS_THEME_LOCKED ATLAS_APPEARANCE_PLAN
export XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share" XDG_STATE_HOME="$HOME/.local/state"
export THEME_APPLY_QUIET=1
mkdir -p "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$TMPDIR" "$HOME/Pictures/Wallpapers"
stow --dir="$repo" --target="$HOME" --no-folding matugen theme-engine quickshell wallpapers
ln -s "$repo/fish/.config/starship_base.toml" "$HOME/.config/starship_base.toml"
engine="$XDG_CONFIG_HOME/theme-engine"
state="$XDG_STATE_HOME/theme"
test -s "$XDG_DATA_HOME/sounds/pixel-quest/index.theme"
"$engine/theme-apply" catppuccin
jq -e '(.style // "atlas") == "atlas"' "$state/appearance.json" >/dev/null

# Simulate upgrading an existing installation with independent user settings.
rm "$state/appearance.json"
mkdir -p "$XDG_STATE_HOME/quickshell" "$XDG_CONFIG_HOME/Kvantum"
printf '%s\n' '{"sound":{"profile":"oxygen","volume":0.35,"controls":false,"notifications":true},"bar":{"layout":"dock"}}' > "$XDG_STATE_HOME/quickshell/prefs.json"
printf '[General]\ntheme=MyTheme\n[Applications]\nOtherTheme=myapp\n' > "$XDG_CONFIG_HOME/Kvantum/kvantum.kvconfig"
"$engine/atlas-cursor" set size 48
before_wall=$(realpath "$state/current.jpg")
before_prefs=$(sha256sum "$XDG_STATE_HOME/quickshell/prefs.json")
"$engine/theme-apply" --preset pixel-quest
previous=$(jq -c .previous "$state/appearance.json")
"$engine/theme-apply" --preset pixel-quest
test "$(jq -c .previous "$state/appearance.json")" = "$previous"
test "$(python3 "$engine/lib/appearance.py" status)" = "Pixel Quest"
jq -e '.style == "pixel" and .size == 48' "$state/cursor.json" >/dev/null
rg -qx 'gtk-font-name=Pixeloid Sans 12' "$state/gtk-4.0-settings.ini"
rg -qx 'font_family[[:space:]]+Pixeloid Mono' "$state/kitty-font.conf"
rg -qx 'font_size[[:space:]]+13\.5' "$state/kitty-font.conf"
rg -qx 'font=Pixeloid Mono:size=13\.5' "$state/foot-appearance.ini"
test "$(fc-match -f '%{family}' sans-serif)" = "Pixeloid Sans"
test "$(fc-match -f '%{family}' monospace)" = "Pixeloid Mono"
test "$(basename "$(realpath "$state/current.jpg")")" = "Arborealis Dusk.png"
for palette in dracula catppuccin-latte materialyou; do
    "$engine/theme-apply" "$palette"
    test "$(python3 "$engine/lib/appearance.py" status)" = Customized
    accent=$(jq -r .primary "$state/palette.json")
    rg -Fq "$accent" "$state/zen-userchrome.css"
    rg -Fq "highlight.color=$accent" "$state/AtlasPixel/AtlasPixel.kvconfig"
    jq -e '.["workbench.productIconTheme"] == "atlas-pixel"' "$state/vscodium.json" >/dev/null
done
"$engine/theme-apply" --style atlas
"$engine/theme-apply" --sound prism
"$engine/atlas-cursor" set style comet
"$engine/theme-apply" --restore
test "$(cat "$state/current-theme")" = catppuccin
test "$(realpath "$state/current.jpg")" = "$before_wall"
jq -e '.desktop == "macos" and .sound == "macos" and .previous == null' "$state/appearance.json" >/dev/null
rg -qx 'font_family[[:space:]]+IBM Plex Mono' "$state/kitty-font.conf"
! rg -q '^font_size[[:space:]]+' "$state/kitty-font.conf"
jq -e '.style == "macos" and .size == 48' "$state/cursor.json" >/dev/null
rg -qx 'theme=MyTheme' "$XDG_CONFIG_HOME/Kvantum/kvantum.kvconfig"
rg -qx 'OtherTheme=myapp' "$XDG_CONFIG_HOME/Kvantum/kvantum.kvconfig"
test "$(sha256sum "$XDG_STATE_HOME/quickshell/prefs.json")" = "$before_prefs"
# Remove only the disposable Stow link, then verify the pre-commit failure.
rm "$XDG_CONFIG_HOME/quickshell/assets/sounds/pixel/stereo/window-new.oga"
before=$(sha256sum "$state"/{appearance,cursor,palette}.json)
if "$engine/theme-apply" --preset pixel-quest; then exit 1; fi
test "$(sha256sum "$state"/{appearance,cursor,palette}.json)" = "$before"
test "$(realpath "$state/current.jpg")" = "$before_wall"
ln -s "$repo/quickshell/.config/quickshell/assets/sounds/pixel/stereo/window-new.oga" "$XDG_CONFIG_HOME/quickshell/assets/sounds/pixel/stereo/window-new.oga"
echo 'Pixel Quest lifecycle passed'

desktops=(atlas pixel-quest windows macos home-computer paper)
for origin in "${desktops[@]}"; do
    for destination in "${desktops[@]}"; do
        [[ "$origin" != "$destination" ]] || continue
        "$engine/theme-apply" --desktop "$origin"
        "$engine/theme-apply" --desktop "$destination"
        jq -e --arg id "$destination" '.desktop == $id and .desktops[$id].palette != null' "$state/appearance.json" >/dev/null
    done
done
"$engine/theme-apply" --desktop paper
jq -e '.style == "nib" and .size == 48' "$state/cursor.json" >/dev/null
rg -qx 'font_family[[:space:]]+Liberation Mono' "$state/kitty-font.conf"
"$engine/theme-apply" --palette ink
jq -e '.desktop == "paper" and .manifest.prompt == "paper" and .sound == "paper"' "$state/appearance.json" >/dev/null
jq -e '.style == "nib" and .size == 48' "$state/cursor.json" >/dev/null
"$engine/theme-apply" --desktop home-computer
jq -e '.style == "home-computer" and .size == 48' "$state/cursor.json" >/dev/null
rg -qx 'font_family[[:space:]]+Cozette Terminal' "$state/kitty-font.conf"
"$engine/theme-apply" --desktop paper
test "$(cat "$state/current-theme")" = ink
"$engine/theme-apply" --desktop pixel-quest
"$engine/theme-apply" --palette dracula
ln -sfn "$before_wall" "$state/current.jpg"
"$engine/theme-apply" --desktop windows
"$engine/theme-apply" --desktop pixel-quest
test "$(cat "$state/current-theme")" = dracula
test "$(realpath "$state/current.jpg")" = "$before_wall"
before=$(sha256sum "$state"/{appearance,cursor,palette}.json)
for args in '--sound windows' '--shape bevel' '--desktop unknown'; do
    if "$engine/theme-apply" $args; then exit 1; fi
done
if "$engine/atlas-cursor" set style facet; then exit 1; fi
test "$(sha256sum "$state"/{appearance,cursor,palette}.json)" = "$before"
"$engine/theme-apply" --desktop windows & first=$!
"$engine/theme-apply" --desktop macos & second=$!
wait "$first"
wait "$second"
desktop=$(jq -r .desktop "$state/appearance.json")
test "$(jq -r .style "$state/cursor.json")" = "$desktop"
echo 'Desktop switch matrix, concurrent switches and ownership passed'

# Fail the compositor reload after the theme publisher writes its files.
before=$(sha256sum "$state"/{appearance,cursor,palette}.json "$state/current-theme" "$state/foot-appearance.ini")
mkdir -p "$sandbox/bin" "$sandbox/run"
cat >"$sandbox/bin/mmsg" <<'SH'
#!/usr/bin/env bash
exit 1
SH
chmod +x "$sandbox/bin/mmsg"
if PATH="$sandbox/bin:$PATH" XDG_RUNTIME_DIR="$sandbox/run" MANGO_INSTANCE_SIGNATURE=atlas-test \
    WAYLAND_DISPLAY=atlas-test "$engine/theme-apply" --desktop atlas; then exit 1; fi
test "$(sha256sum "$state"/{appearance,cursor,palette}.json "$state/current-theme" "$state/foot-appearance.ini")" = "$before"

# Upgrade a Pixel visual style over an older Dock, including its restore point.
previous=$(jq -cn --arg wall "$before_wall" '{style:"atlas",palette:"dracula",sound:"oxygen",cursor:"comet",wallpaper:$wall,live:"",remembered:""}')
jq -n --argjson previous "$previous" '{style:"pixel",sound:"pixel",$previous}' >"$state/appearance.json"
"$engine/theme-apply" "$(cat "$state/current-theme")"
jq -e '.desktop == "pixel-quest" and .previous.desktop == "macos"' "$state/appearance.json" >/dev/null
"$engine/theme-apply" --restore
jq -e '.desktop == "macos" and .previous == null' "$state/appearance.json" >/dev/null
test "$(cat "$state/current-theme")" = dracula
echo 'Partial commit rollback and legacy Pixel over Dock restore passed'
