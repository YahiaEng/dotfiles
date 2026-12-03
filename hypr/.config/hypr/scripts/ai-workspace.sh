#!/usr/bin/env bash
# The AI button, Super+0 and dashboard launches share one native destination.
set -euo pipefail
desktop=${XDG_CURRENT_DESKTOP:-Hyprland}
case ${desktop,,} in
    *niri*)    niri msg action focus-workspace ai ;;
    *mango*)   mmsg dispatch view,10 ;;
    *umbriel*) umbriel msg workspace-switch ai ;;
    *)         hyprctl dispatch 'hl.dsp.focus({workspace=10})' ;;
esac >/dev/null
[[ ${1:-} != --focus-only ]] || exit 0

# Only start tools missing from this output's AI workspace. A failed IPC
# query exits before launching anything.
case ${desktop,,} in
    *niri*)
        id=$(niri msg -j workspaces | jq -er '.[] | select(.name=="ai") | .id')
        present=$(niri msg -j windows | jq -r --argjson id "$id" '.[] | select(.workspace_id==$id) | .app_id')
        ;;
    *mango*)
        output=$(mmsg get all-monitors | jq -er '.monitors[] | select(.active) | .name')
        present=$(mmsg get all-clients | jq -r --arg output "$output" '.clients[] | select(.monitor==$output and (.tags | index(10))) | .appid')
        ;;
    *umbriel*)
        id=$(umbriel workspaces --json | jq -er '.[] | select(.name=="ai" and .focused) | .id')
        present=$(umbriel windows --json | jq -r --arg id "$id" '.[] | select(.workspace==$id) | .app_id')
        ;;
    *)
        present=$(hyprctl clients -j | jq -r '.[] | select(.workspace.id==10) | .class')
        ;;
esac

if ! grep -Fxq ai-claude-code <<< "$present"; then
    uwsm app -- kitty --class ai-claude-code --title 'Claude Code' -- claude || notify-send -a "AI Workspace" "Claude Code did not start" || true
fi
if ! grep -Fxq ai-local-models <<< "$present"; then
    "$HOME/.config/hypr/scripts/ai-local-models.sh"
fi
