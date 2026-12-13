function codex --description 'Use the Paper syntax theme when Codex has no theme preference'
    set -l atlas_state "$HOME/.local/state"
    set -q XDG_STATE_HOME[1]; and set atlas_state "$XDG_STATE_HOME"
    set -l palette_file "$atlas_state/theme/current-theme"

    if isatty stdin; and isatty stdout; and test -r "$palette_file"
        read -l palette < "$palette_file"
        if test "$palette" = paper
            set -l config "$HOME/.config"
            set -q XDG_CONFIG_HOME[1]; and set config "$XDG_CONFIG_HOME"
            set -l codex_dir "$HOME/.codex"
            set -q CODEX_HOME[1]; and set codex_dir "$CODEX_HOME"
            set -l source "$config/theme-engine/codex/atlas-paper.tmTheme"
            set -l destination "$codex_dir/themes/atlas-paper.tmTheme"

            if test -r "$source"; and not test -e "$destination"; and not test -L "$destination"
                mkdir -p "$codex_dir/themes"; and ln -sT -- "$source" "$destination"
            end

            # An explicit user or project syntax theme takes precedence.
            if test -r "$destination"; and python3 -c '
import sys
import tomllib
from pathlib import Path

cwd = Path.cwd()
configs = [Path(sys.argv[1]) / "config.toml"]
configs.extend(parent / ".codex/config.toml" for parent in (cwd, *cwd.parents))
try:
    for config in configs:
        if config.is_file() and tomllib.loads(config.read_text()).get("tui", {}).get("theme"):
            sys.exit(1)
except (OSError, ValueError, AttributeError):
    sys.exit(1)
' "$codex_dir"
                command codex -c 'tui.theme="atlas-paper"' $argv
                return
            end
        end
    end
    command codex $argv
end
