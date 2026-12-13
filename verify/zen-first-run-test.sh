#!/usr/bin/env bash
# Launch a newly provisioned Zen profile through the browser's default entry point.
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config"
export XDG_CACHE_HOME="$HOME/.cache" XDG_DATA_HOME="$HOME/.local/share"
export THEME_APPLY_QUIET=1
unset DISPLAY WAYLAND_DISPLAY DBUS_SESSION_BUS_ADDRESS HYPRLAND_INSTANCE_SIGNATURE MANGO_INSTANCE_SIGNATURE NIRI_SOCKET UMBRIEL_SOCKET
mkdir -m 700 -p "$HOME"
stow --dir="$repo" --target="$HOME" --no-folding theme-engine matugen quickshell wallpapers
ln -s "$repo/fish/.config/starship_base.toml" "$XDG_CONFIG_HOME/starship_base.toml"
seed="$XDG_CONFIG_HOME/theme-engine/zen-first-run"
mkdir -p "$XDG_CONFIG_HOME/zen"
"$seed"
"$XDG_CONFIG_HOME/theme-engine/theme-apply" catppuccin
python3 - "$seed" <<'PY'
import configparser
import os
from pathlib import Path
import runpy
import socket
import subprocess
import sys
import time

module = runpy.run_path(sys.argv[1])
root = Path(os.environ["XDG_CONFIG_HOME"]) / "zen"
config = configparser.ConfigParser(interpolation=None)
config.read(root / "profiles.ini")
profile = root / config["Profile0"]["Path"]
styles = profile / "chrome/userChrome.css"
assert styles.is_symlink() and "--atlas-zen-glass" in styles.read_text()
prefs = profile / "user.js"
original = prefs.read_text()
assert "marionette" not in original
with socket.socket() as port:
    port.bind(("127.0.0.1", 0))
    number = port.getsockname()[1]
prefs.write_text(original + f'user_pref("marionette.port", {number});\n')
env = os.environ | {"MOZ_HEADLESS": "1", "MOZ_REMOTE_ALLOW_SYSTEM_ACCESS": "1"}
with (root / "verification.log").open("w") as log:
    process = subprocess.Popen(["zen-browser", "--no-remote", "--marionette", "about:blank"],
                               env=env, stdout=log, stderr=log)
    try:
        for _ in range(120):
            try:
                connection = socket.create_connection(("127.0.0.1", number), timeout=0.25)
                break
            except OSError:
                if process.poll() is not None:
                    raise RuntimeError("Zen exited before it opened the normal profile") from None
                time.sleep(0.1)
        else:
            raise RuntimeError("Zen did not start its default profile")
        with connection:
            connection.settimeout(25)
            browser = module["Marionette"](connection)
            browser.call("Marionette:SetContext", {"value": "chrome"})
            state = browser.script("""
                const {ExtensionParent} = ChromeUtils.importESModule("resource://gre/modules/ExtensionParent.sys.mjs");
                const config = arguments[0].every(name => Services.prefs.getBoolPref(name, false));
                const extension = ExtensionParent.GlobalManager.getExtension(arguments[1]);
                const scheme = Services.prefs.getBoolPref("widget.transparent-windows", false);
                return {config, scheme, url: extension?.baseURI.resolve("data-viewer/data-viewer.html")};
                """, list(module["DEFAULTS"]), module["ADDON_ID"])
            assert state["config"] and state["scheme"] and state.get("url"), state
            browser.call("Marionette:SetContext", {"value": "content"})
            browser.call("WebDriver:Navigate", {"url": state["url"]})
            settings = browser.script("""
                const done = arguments[arguments.length - 1];
                browser.storage.local.get("transparentZenSettings").then(
                    value => done(value.transparentZenSettings), () => done(null));
                """, asynchronous=True)
            assert all(settings[key] is value for key, value in
                       (("enableStyling", True), ("forceStyling", False),
                        ("disableHover", True), ("disableFooter", True)))
            browser.call("Marionette:Quit", {"flags": ["eAttemptQuit"]})
            browser.stream.close()
        assert process.wait(timeout=15) == 0
    finally:
        if process.poll() is None:
            process.terminate()
            process.wait(timeout=5)
        prefs.write_text(original)

# A subsequent stow pass must preserve the user's own profile configuration.
prefs.write_text(prefs.read_text() + 'user_pref("atlas.test.preserve", true);\n')
subprocess.run([sys.argv[1]], check=True)
assert 'user_pref("atlas.test.preserve", true);' in prefs.read_text()
PY
echo "Fresh Zen profile, generated chrome, active signed extension, layout defaults and restow preservation passed."
