#!/usr/bin/env bash
# Exercise real publications and recovery with a disposable home.
set -euo pipefail
repo=$(cd -- "$(dirname -- "$0")/.." && pwd)
fixture=$(mktemp -d /tmp/atlas-publish.XXXXXXXX)
trap 'rm -rf -- "$fixture"' EXIT
export HOME="$fixture/home" XDG_RUNTIME_DIR="$fixture/runtime"
export XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share" XDG_STATE_HOME="$HOME/.local/state"
export THEME_APPLY_QUIET=1
unset WAYLAND_DISPLAY DISPLAY DBUS_SESSION_BUS_ADDRESS HYPRLAND_INSTANCE_SIGNATURE MANGO_INSTANCE_SIGNATURE NIRI_SOCKET UMBRIEL_SOCKET
mkdir -p "$HOME/Pictures/Wallpapers" "$XDG_CONFIG_HOME" "$XDG_RUNTIME_DIR" "$fixture/bin"
stow --dir="$repo" --target="$HOME" --no-folding matugen theme-engine quickshell wallpapers
ln -s "$repo/fish/.config/starship_base.toml" "$XDG_CONFIG_HOME/starship_base.toml"

apply="$XDG_CONFIG_HOME/theme-engine/theme-apply"
state="$XDG_STATE_HOME/theme"
journal="$XDG_STATE_HOME/atlas-shell/theme-transaction"
colors="$XDG_CONFIG_HOME/luciole/colors.toml"
folder="$XDG_DATA_HOME/icons/Atlas-Files-atlas/scalable/places/folder.svg"
editor="$XDG_CONFIG_HOME/VSCodium/User/settings.json"
chooser="$XDG_CONFIG_HOME/Kvantum/kvantum.kvconfig"
mkdir -p "${editor%/*}" "${chooser%/*}" "$XDG_CONFIG_HOME/satty"
cat > "$editor" <<'JSON'
{
  // Keep this comment
  "workbench.iconTheme": "local-icons",
  "editor.tabSize": 3,
  "editor.tokenColorCustomizations": {"textMateRules": [{"scope": "custom", "settings": {"fontStyle": "italic"}}]},
  "editor.semanticTokenColorCustomizations": {"rules": {"function": {"bold": true}}},
  "workbench.colorCustomizations": {"terminal.background": "#192326", "terminal.ansiBrightBlue": "#b1d2fc"},
}
JSON

check_editor() {
    PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$XDG_CONFIG_HOME/theme-engine/lib" python3 - "$state" "$editor" <<'PY'
from pathlib import Path
import sys

from codium_settings import settings
from starship_prompt import luminance
from terminal_palette import ANSI_NAMES, resolved

root, user = map(Path, sys.argv[1:])
editor = settings(user)
assert editor["workbench.iconTheme"] == "local-icons"
assert editor["workbench.colorTheme"] == (root / "mode").read_text().strip().title() + " Modern"
colors = editor["workbench.colorCustomizations"]
assert colors == settings(root / "vscodium.json")["workbench.colorCustomizations"]
assert colors["editor.background"] == settings(root / "palette.json")["background"]
terminal = resolved(root)
assert colors["terminal.background"] == terminal["background"]
assert colors["terminalCursor.foreground"] == terminal["cursor"]
for slot in range(16):
    name = ("Bright" if slot >= 8 else "") + ANSI_NAMES[slot % 8]
    assert colors["terminal.ansi" + name] == terminal[f"color{slot}"]
tokens = editor["editor.tokenColorCustomizations"]
assert tokens.pop("textMateRules")[0]["settings"] == {"fontStyle": "italic"}
rules = editor["editor.semanticTokenColorCustomizations"]["rules"]
assert rules["function"] == {"foreground": tokens["functions"], "bold": True}
assert rules["method"]["foreground"] == tokens["functions"]
for fg in tokens.values():
    for bg in ("editor.background", "editor.lineHighlightBackground", "editor.selectionBackground"):
        low, high = sorted((luminance(fg), luminance(colors[bg])))
        assert (high + .05) / (low + .05) >= 4.5, (fg, bg)
PY
}
printf '[General]\ntheme=LocalTheme\n' > "$chooser"
printf 'user customization\n' > "$XDG_CONFIG_HOME/satty/config.toml"

"$apply" catppuccin
check_editor
# Reapply must repair an older editor output without a palette switch.
printf '{}\n' > "$state/vscodium.json"
rg -qx '"use_git_executable" = true' "$state/starship-prompt.toml"
# Refreshing the active appearance repairs missing file-icon artwork.
original_icon=$(sha256sum "$folder")
rm "$folder"
old_workgroup="${folder%/*}/network-workgroup.svg"
printf '<svg><path d="M4 9l6-4m-6 5 6 4M4 9a2 2"/></svg>\n' > "$old_workgroup"
"$apply" --current
check_editor
[[ $(sha256sum "$folder") == "$original_icon" ]]
test ! -e "$old_workgroup"
# Luciole reads the live icon-theme setting even when palette and fonts are shared.
(
    STATE_DIR="$state"
    source "$XDG_CONFIG_HOME/theme-engine/lib/reload.sh"
    theme_engine_apply_icon_theme() { touch "$fixture/icon-theme-reloaded"; }
    printf '%s\n' "$state/gtk-4.0-settings.ini" > "$fixture/icons-changed"
    DBUS_SESSION_BUS_ADDRESS="unix:path=$fixture/no-session" theme_engine_reload "$fixture/icons-changed"
    test -f "$fixture/icon-theme-reloaded"
)
# Upgrading removes the independent motion data without touching the layout choices.
for old_motion in atlas smooth elastic; do
    printf '%s\n' "$old_motion" > "$state/motion-style"
    jq --arg old "$old_motion" '.desktops.atlas.motion = $old | .motion = {motion_style: $old}' \
        "$state/appearance.json" > "$fixture/legacy-appearance.json"
    mv "$fixture/legacy-appearance.json" "$state/appearance.json"
    cat > "${journal%/*}/mango-layout.conf" <<'LAYOUT'
# Atlas {"spacing":"spacious","borders":"on","speed":"relaxed"}
gap_outer_horizontal=28
border_px=2
animation_duration_move=320
animation_duration_open=320
animation_duration_tag=320
LAYOUT
    "$apply" --resume
    test ! -e "$state/motion-style"
    jq -e '.motion.desktop == "atlas" and .motion.workspace.duration_ms == 280 and
           (.desktops.atlas | has("motion") | not)' "$state/appearance.json" >/dev/null
    grep -qx 'gap_outer_horizontal=28' "${journal%/*}/mango-layout.conf"
    grep -qx 'border_px=2' "${journal%/*}/mango-layout.conf"
    ! grep -q 'animation_duration_\|"speed"' "${journal%/*}/mango-layout.conf"
done
if "$apply" --motion smooth >"$fixture/retired-motion.log" 2>&1; then
    echo "The retired motion command was accepted" >&2
    exit 1
fi
grep -q 'theme-apply --desktop' "$fixture/retired-motion.log"
snapshot() {
    sha256sum "$colors" "$folder" "$editor" "$chooser" "$state/"{appearance.json,gtk-4.0-settings.ini,current-theme,mode}
    readlink "$state/current.jpg"
}
before=$(snapshot)
test "$(cat "$XDG_CONFIG_HOME/satty/config.toml")" = "user customization"

# Fail in the publisher after the Luciole palette changed, before the
# generated shell snapshot is replaced.
render="$fixture/render"
mkdir -p "$render"
(
    LIB_DIR="$XDG_CONFIG_HOME/theme-engine/lib"
    PALETTES_DIR="$XDG_CONFIG_HOME/theme-engine/palettes"
    STATE_DIR="$state"
    source "$LIB_DIR/generate.sh"
    export ATLAS_APPEARANCE_PLAN="$fixture/selection.json"
    python3 "$LIB_DIR/appearance.py" --palette dracula > "$ATLAS_APPEARANCE_PLAN"
    theme_engine_generate dracula "$render"
    printf 'dracula\n' > "$render$state/current-theme"
)
PYTHONPATH="$XDG_CONFIG_HOME/theme-engine/lib" PYTHONDONTWRITEBYTECODE=1 \
    python3 - "$render$state" "$colors" <<'PYFAULT'
from pathlib import Path
import sys
from unittest.mock import patch

import publication

render, colors = map(Path, sys.argv[1:])
publish = publication.publish_file

def fail_after_palette(content, dest, after, before):
    publish(content, dest, after, before)
    if dest == colors:
        raise OSError("injected fault after Luciole palette publication")

with patch.object(publication, "publish_file", fail_after_palette):
    try:
        publication.apply(render, "--palette", "dracula", "false", "false")
    except OSError as error:
        assert "injected fault" in str(error), error
    else:
        raise RuntimeError("publication did not reach the injected fault")
assert publication.recover() == 0
PYFAULT
test "$(snapshot)" = "$before"
test ! -e "$journal"

# An actual failed compositor reload after every output was published.
cat > "$fixture/bin/mmsg" <<'SH'
#!/usr/bin/env bash
if [[ ${WAIT_IN_RELOAD:-} == 1 ]]; then
    touch "$XDG_RUNTIME_DIR/published"
    while [[ ! -e "$XDG_RUNTIME_DIR/release" ]]; do sleep .05; done
fi
exit 1
SH
chmod +x "$fixture/bin/mmsg"
fault_apply() {
    PATH="$fixture/bin:$PATH" MANGO_INSTANCE_SIGNATURE=atlas-test WAYLAND_DISPLAY=atlas-test "$apply" "$@"
}
if fault_apply --desktop pixel-quest; then
    echo "Expected the compositor reload to fail" >&2
    exit 1
fi
test "$(snapshot)" = "$before"
test ! -e "$journal"

# Kill the apply after publication, edit one published file independently,
# then exercise recovery through the regular lock and entry point.
export PUBLISH_TEST_APPLY="$apply" PUBLISH_TEST_PATH="$fixture/bin:$PATH"
python3 - <<'PY'
import os
from pathlib import Path
import subprocess
import time

runtime = Path(os.environ["XDG_RUNTIME_DIR"])
process = subprocess.Popen([os.environ["PUBLISH_TEST_APPLY"], "--desktop", "pixel-quest"],
                           env=os.environ | dict(PATH=os.environ["PUBLISH_TEST_PATH"],
                                                 MANGO_INSTANCE_SIGNATURE="atlas-test",
                                                 WAYLAND_DISPLAY="atlas-test",
                                                 WAIT_IN_RELOAD="1"))
try:
    for attempt in range(800):
        if (runtime / "published").exists():
            break
        if process.poll() is not None:
            raise RuntimeError("apply exited before reaching reload")
        time.sleep(.025)
    else:
        raise TimeoutError("reload marker was not created")
finally:
    if process.poll() is None:
        process.kill()
        process.wait()
    (runtime / "release").touch()
PY
test -d "$journal"
printf '\n# local edit after publication\n' >> "$colors"
edited=$(sha256sum "$colors")
if "$apply" --desktop windows >"$fixture/recover.log" 2>&1; then
    echo "Expected the recovery conflict to stop the next apply" >&2
    exit 1
fi
test ! -e "$journal"
grep -Fq "rollback conflict, preserved concurrent edit: $colors" "$fixture/recover.log"
test "$(sha256sum "$colors")" = "$edited"
test "$(snapshot | tail -n +2)" = "$(tail -n +2 <<<"$before")"

"$apply" --font "Atlas test missing font"
jq -e '.profile.fontFallbacks.mono.requested == "Atlas test missing font"
       and .profile.fonts.mono == .profile.fontFallbacks.mono.selected' "$state/appearance.json" >/dev/null
resolved=$(jq -er .profile.fonts.mono "$state/appearance.json")
test "$resolved" = "$(cat "$state/mono-font")"
grep -Fq "font_family      $resolved" "$state/kitty-font.conf"
grep -Fq "font=$resolved:size=" "$state/foot-appearance.ini"
grep -Fq "// Keep this comment" "$editor"
grep -Fq '"editor.tabSize": 3,' "$editor"

"$apply" catppuccin-latte
test "$(jq -er .mode "$state/appearance.json")" = light
test "$(cat "$state/mode")" = light
"$apply" --font "$resolved"
check_editor
jq -e '.mode == "light" and .paletteName == "catppuccin-latte"' "$state/appearance.json" >/dev/null
echo "Theme publication, interruption, concurrent edit, and font fallback checks passed."

# A previously installed Paper default should heal on resume.
"$apply" --desktop paper
rg -qx '"use_git_executable" = true' "$state/starship-prompt.toml"
test "$(basename "$(realpath "$state/current.jpg")")" = Volna.jpg
ln -sfn "$HOME/Pictures/Wallpapers/paper/Estuary.webp" "$state/current.jpg"
printf 'Estuary.webp\n' > "$state/last-wallpaper/paper"
"$apply" --resume
test "$(cat "$state/last-wallpaper/paper")" = Volna.jpg
rg -q '^    opaque_terminal = true,$' "$state/hyprland-tokens.lua"
rg -qx 'alpha=1' "$state/foot-appearance.ini"
PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$XDG_CONFIG_HOME/theme-engine/lib" python3 - "$state/kitty.conf" <<'PY'
import sys
from pathlib import Path

from starship_prompt import luminance

colors = dict(line.split(maxsplit=1) for line in Path(sys.argv[1]).read_text().splitlines())

def contrast(first, second):
    dark, light = sorted((luminance(colors[first]), luminance(colors[second])))
    return (light + 0.05) / (dark + 0.05)

assert colors["background_opacity"] == "1.0"
assert contrast("foreground", "background") >= 7
assert contrast("selection_foreground", "selection_background") >= 4.5
for slot in range(16):
    color = f"color{slot}"
    assert contrast(color, "background") >= 4.5, color
PY
check_editor
"$apply" --palette ink
check_editor
test "$(basename "$(realpath "$state/current.jpg")")" = Path.jpg
! rg -q '^    opaque_terminal = true,$' "$state/hyprland-tokens.lua"
"$apply" --desktop atlas
jq --arg wall "$HOME/Pictures/Wallpapers/ink/Shoreline.png" \
    '.desktops.paper |= (.wallpaper = $wall | .remembered = "Shoreline.png")' \
    "$state/appearance.json" > "$fixture/legacy-ink.json"
mv "$fixture/legacy-ink.json" "$state/appearance.json"
"$apply" --desktop paper
test "$(cat "$state/current-theme")" = ink
test "$(basename "$(realpath "$state/current.jpg")")" = Path.jpg
echo "Paper wallpaper migration, Ink switching and terminal contrast passed."
for palette in materialyou materialyou-light; do
    "$apply" --palette "$palette"
    check_editor
done
echo "VSCodium mode, syntax contrast, terminal colors and local settings passed."
