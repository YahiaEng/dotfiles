#!/usr/bin/env bash
# Use the upstream Electron build so the desktop entry and portal ID agree.
set -euo pipefail
version=3.0.1
digest=73c47c0790c64a65840418c8575cc9f86aa7b078d8a1a1bd2d91f334bb3c303a
prefix="$HOME/.local/opt"
dest="$prefix/kando-$version"
bin="$HOME/.local/bin/kando"
mkdir -p "$prefix" "$HOME/.local/bin"
if [[ ( -e "$bin" || -L "$bin" ) && ! "$bin" -ef "$dest/kando" ]]; then
    echo "Keeping existing $bin. Atlas requires Kando 3." >&2
    exit 0
fi
if [[ ! -x "$dest/kando" ]]; then
    tmp=$(mktemp -d "$prefix/kando.XXXXXXXX")
    trap 'rm -rf -- "$tmp"' EXIT
    curl -fLSs --retry 3 "https://github.com/kando-menu/kando/releases/download/v$version/Kando-linux-x64-$version.zip" -o "$tmp/kando.zip"
    echo "$digest  $tmp/kando.zip" | sha256sum --check
    unzip -q "$tmp/kando.zip" -d "$tmp"
    test -x "$tmp/Kando-linux-x64/kando"
    mv -T "$tmp/Kando-linux-x64" "$dest"
fi
if [[ ! -e "$bin" ]]; then ln -sr "$dest/kando" "$bin"; fi
icon="$HOME/.local/share/icons/hicolor/256x256/apps/menu.kando.Kando.png"
if [[ ! -e "$icon" ]]; then
    install -Dm644 "$dest"/resources/app/.webpack/main/assets/icon.*.png "$icon"
fi
