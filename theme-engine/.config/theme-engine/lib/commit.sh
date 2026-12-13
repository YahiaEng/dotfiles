#!/usr/bin/env bash
# The caller holds the theme lock through publication, reload and recovery.

theme_engine_commit() {
    local remove_wallpaper=false
    if [[ -e "$2/remove-wallpaper-memory" ]]; then remove_wallpaper=true; fi
    python3 "$LIB_DIR/publication.py" apply "$2$STATE_DIR" "$3" "$1" "$remove_wallpaper" "$4"
}

theme_engine_recover() {
    python3 "$LIB_DIR/publication.py" recover
}

theme_engine_commit_finished() {
    python3 "$LIB_DIR/publication.py" finish
}
