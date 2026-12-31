#!/usr/bin/env bash
# Exercise the real preview renderer without publishing a desktop.
set -euo pipefail
repo=$(cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME=$tmp/home XDG_CACHE_HOME=$tmp/cache
unset ATLAS_APPEARANCE_PLAN
engine=$HOME/.config/theme-engine
state=$HOME/.local/state/theme
mkdir -p "$state" "$engine/palettes" "$tmp/bin"
source_dir=$repo/theme-engine/.config/theme-engine
cp "$source_dir/theme-preview" "$engine/"
cp "$source_dir/palettes/"{catppuccin-latte,gruvbox}.json "$engine/palettes/"
ln -s "$source_dir/lib" "$engine/lib"
ln -s "$repo/matugen/.config/matugen" "$HOME/.config/matugen"
wall=$repo/wallpapers/Pictures/Wallpapers
ln -s "$wall/gruvbox/5-pixels.jpg" "$state/current.jpg"
MATUGEN=$(command -v matugen)
export RENDER_COUNT=$tmp/renders MATUGEN
cat > "$tmp/bin/matugen" <<'COUNT'
#!/usr/bin/env bash
echo render >> "$RENDER_COUNT"
exec "$MATUGEN" "$@"
COUNT
chmod +x "$tmp/bin/matugen"
export PATH=$tmp/bin:$PATH
preview() { "$engine/theme-preview" > "$tmp/$1"; }
preview first
jq -e 'length == 4 and all(.[]; .palette.primary)' "$tmp/first" >/dev/null
preview repeat
cmp "$tmp/first" "$tmp/repeat"
echo '{"desktop":"atlas"}' > "$state/appearance.json"
preview atlas
cmp "$tmp/first" "$tmp/atlas"
[[ $(wc -l < "$RENDER_COUNT") == 4 ]]
echo '{"desktop":"macos"}' > "$state/appearance.json"
preview mac
ln -sfn "$wall/catppuccin-latte/Golden Coast.jpg" "$state/current.jpg"
preview changed
python3 - "$tmp" <<'PY'
import json, sys
from pathlib import Path
def palette(file):
    return {entry["name"]:entry["palette"] for entry in json.loads((Path(sys.argv[1])/file).read_text())}
first,mac,changed=map(palette,("first","mac","changed"))
assert first["catppuccin-latte"] != mac["catppuccin-latte"]
assert first["gruvbox"] == mac["gruvbox"] == changed["gruvbox"]
assert mac["materialyou"] != changed["materialyou"]
PY
cp "$source_dir/palettes/nord.json" "$engine/palettes/"
preview added
jq -e 'length == 5 and any(.[]; .name == "nord")' "$tmp/added" >/dev/null
printf 'broken\n' > "$XDG_CACHE_HOME/atlas-shell/palette-catalog.json"
preview repaired
cmp "$tmp/added" "$tmp/repaired"
catalog="$XDG_CACHE_HOME/atlas-shell/palette-catalog.json"
jq '.entries |= .[1:]' "$catalog" > "$tmp/partial"
cp "$tmp/partial" "$catalog"
preview complete
cmp "$tmp/added" "$tmp/complete"
rm "$state/current.jpg"
preview missing
jq -e 'all(.[] | select(.name | startswith("materialyou")); .palette == null)' "$tmp/missing" >/dev/null
echo "Preview reuse, macOS override, wallpaper, catalog additions, corruption and missing inputs passed."
