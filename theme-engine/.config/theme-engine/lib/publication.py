"""Publish the staged theme and recover only writes owned by this apply."""
import configparser
import hashlib
import json
import os
import re
import shutil
import stat
import sys
import tarfile
import tempfile
import tomllib
from contextlib import contextmanager
from pathlib import Path

sys.dont_write_bytecode = True
import codium_settings
import luciole_theme
import quest_widgets
import window_layout

HOME = Path.home()
STATE = HOME / ".local/state/theme"
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config")
DATA = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share")
JOURNAL = STATE.parent / "atlas-shell/theme-transaction"
ENGINE = Path(__file__).resolve().parents[1]


def sync_directory(path):
    fd = os.open(path, os.O_DIRECTORY)
    try:
        os.fsync(fd)
    finally:
        os.close(fd)


def fingerprint(path):
    try:
        info = path.lstat()
    except FileNotFoundError:
        return None
    if stat.S_ISLNK(info.st_mode):
        return {"link": os.readlink(path)}
    if not stat.S_ISREG(info.st_mode):
        raise ValueError(f"expected a file at {path}")
    with path.open("rb") as stream:
        return {"hash": hashlib.file_digest(stream, "sha256").hexdigest(),
                "mode": stat.S_IMODE(info.st_mode)}


def publish_file(input_file, dest, expected, before):
    if expected is None:
        if fingerprint(dest) != before:
            raise ValueError(f"concurrent edit before removal: {dest}")
        dest.unlink()
    else:
        dest.parent.mkdir(parents=True, exist_ok=True)
        fd, tmp = tempfile.mkstemp(prefix=".atlas-theme-", dir=dest.parent)
        os.close(fd)
        scratch = Path(tmp)
        try:
            if "link" in expected:
                scratch.unlink()
                scratch.symlink_to(expected["link"])
            else:
                with scratch.open("wb") as copy:
                    shutil.copyfileobj(input_file, copy)
                    os.fchmod(copy.fileno(), expected["mode"])
                    copy.flush()
                    os.fsync(copy.fileno())
            if fingerprint(dest) != before:
                raise ValueError(f"concurrent edit before replacement: {dest}")
            scratch.replace(dest)
        finally:
            scratch.unlink(missing_ok=True)


def finalize():
    # Removing the journal name is the commit point. Cleanup can be interrupted.
    with tempfile.TemporaryDirectory(dir=JOURNAL.parent) as tmp:
        JOURNAL.rename(Path(tmp) / "finished")
        sync_directory(JOURNAL.parent)


def recover():
    if not JOURNAL.exists():
        return 0
    conflicts = False
    history = json.loads((JOURNAL / "manifest.json").read_text())
    progress = (JOURNAL / "progress").read_text().splitlines()
    parents = set()
    with tarfile.open(JOURNAL / "files.tar", "r") as files:
        for index in reversed(progress):
            entry = history[int(index)]
            dest = Path(entry["dest"])
            if str(dest.parent.resolve()) != entry["parent"]:
                print(f"theme-apply: rollback conflict, parent changed: {dest}", file=sys.stderr)
                conflicts = True
                continue
            try:
                current = fingerprint(dest)
            except ValueError as error:
                print(f"theme-apply: rollback conflict, {error}", file=sys.stderr)
                conflicts = True
                continue
            if current == entry["before"]:
                continue
            if current != entry["after"]:
                print(f"theme-apply: rollback conflict, preserved concurrent edit: {dest}", file=sys.stderr)
                conflicts = True
                continue
            with restore_data(files, index, entry["before"]) as previous:
                try:
                    publish_file(previous, dest, entry["before"], current)
                except ValueError as error:
                    print(f"theme-apply: rollback conflict, {error}", file=sys.stderr)
                    conflicts = True
                    continue
            parents.add(dest.parent)
    for parent in parents:
        sync_directory(parent)
    finalize()
    return 2 if conflicts else 0


@contextmanager
def restore_data(files, index, before):
    if before is not None and "hash" in before:
        with files.extractfile(index) as content:
            yield content
    else:
        yield None


@contextmanager
def captured(path, work, name):
    before = fingerprint(path)
    staged = work / name
    if before is not None:
        if "link" in before:
            raise ValueError(f"expected user-owned file at {path}; found a symlink")
        shutil.copy2(path, staged)
        if fingerprint(staged) != before:
            raise ValueError(f"concurrent edit while reading {path}")
    yield staged, before


def browser_profiles():
    roots = ((CONFIG / "zen", True), (HOME / ".zen", True),
             (CONFIG / "mozilla/firefox", False), (HOME / ".mozilla/firefox", False))
    visited = set()
    for directory, zen in roots:
        root = directory.resolve()
        if root in visited:
            continue
        visited.add(root)
        paths = set()
        for filename in ("profiles.ini", "installs.ini"):
            config = configparser.ConfigParser(interpolation=None, strict=False)
            try:
                config.read(root / filename)
            except (configparser.Error, UnicodeError) as error:
                print(f"theme-apply: skipped {root / filename}: {error}", file=sys.stderr)
                continue
            for section in config.sections():
                if section.startswith("Profile") and config.get(section, "IsRelative", fallback="1") == "1":
                    paths.add(config.get(section, "Path", fallback=""))
                elif filename == "installs.ini" or section.startswith("Install"):
                    paths.add(config.get(section, "Default", fallback=""))
        for relative in sorted(paths):
            profile = (root / relative).resolve()
            if relative and profile.is_relative_to(root) and profile != root and profile.is_dir():
                yield profile, zen


def publication_files(rendered, work, request, palette, remove_wallpaper, partial):
    contract = json.loads((ENGINE / "contract.json").read_text())
    optional = {"AtlasPixel", "current.jpg", "font-choice", "last-wallpaper", "current-theme"}
    required = ({item["name"] for item in contract["files"]}
                | set(contract["presence_only_files"]) | {"mode"})
    validation = {"mode", "appearance.json", "palette.json", "motion.json", "cursor.json",
                  "gtk-3.0-settings.ini", "gtk-4.0-settings.ini", "vscodium.json",
                  "kitty-font.conf", "foot-appearance.ini", "fonts.conf", "ui-font", "mono-font"} if partial else required
    missing = validation - {path.name for path in rendered.iterdir() if path.is_file()}
    if missing:
        raise ValueError("missing staged theme files: " + ", ".join(sorted(missing)))

    for path in sorted(rendered.rglob("*")):
        relative = path.relative_to(rendered)
        if relative.parts[0] not in required | optional or (not path.is_symlink() and path.is_dir()):
            continue
        if path.name == "appearance.json" or (partial and path.name in ("mode", "motion.json", "palette.json")):
            continue
        if path.suffix in (".toml", ".json", ".ini"):
            if path.suffix == ".toml":
                tomllib.loads(path.read_text())
            elif path.suffix == ".json":
                json.loads(path.read_text())
            else:
                configparser.ConfigParser(interpolation=None).read_string(path.read_text())
        yield path, STATE / relative, None

    if remove_wallpaper:
        yield None, STATE / "last-wallpaper" / palette, None

    # Supported app links to the generated config. Preserve folded Stow directories.
    wires = {
        "yazi/theme.toml": "yazi.toml",
        "satty/config.toml": "satty.toml",
        "zellij/config.kdl": "zellij.kdl",
        "zellij/layouts/rice.kdl": "zellij-layout.kdl",
        "gtk-3.0/settings.ini": "gtk-3.0-settings.ini",
        "gtk-4.0/settings.ini": "gtk-4.0-settings.ini",
    }
    for index, (relative, target) in enumerate(wires.items()):
        dest = HOME / ".config" / relative
        if any(path.is_symlink() for path in dest.parents if path.is_relative_to(HOME / ".config") and path != HOME / ".config"):
            print(f"theme-apply: skipped folded configuration directory for {dest}", file=sys.stderr)
            continue
        if dest.is_symlink() and dest.resolve() == (STATE / target).resolve():
            continue
        if os.path.lexists(dest):
            print(f"theme-apply: preserved existing configuration at {dest}", file=sys.stderr)
            continue
        link = work / f"link-{index}"
        link.symlink_to(STATE / target)
        yield link, dest, (None,)

    if not partial:
        yield rendered / "luciole-colors.toml", CONFIG / "luciole/colors.toml", None
    for file in sorted((rendered / "file-icons").rglob("*")):
        if file.is_file():
            yield file, DATA / "icons" / file.relative_to(rendered / "file-icons"), None
    if (rendered / "luciole-icons.json").is_file():
        # The old public-share drawing would shadow the new workgroup device.
        old_share_mark = b'd="M4 9l6-4m-6 5 6 4M4 9a2 2'
        for style in luciole_theme.STYLES:
            obsolete = DATA / "icons" / f"Atlas-Files-{style}/scalable/places/network-workgroup.svg"
            before = fingerprint(obsolete)
            if before and "hash" in before and old_share_mark in obsolete.read_bytes():
                yield None, obsolete, (before,)

    app_path = rendered / "appearance.json"
    app = json.loads(app_path.read_text())
    icon_link = quest_widgets.DIRECTORY / "AtlasPixel"
    chooser = quest_widgets.CHOOSER
    if not partial and app.get("style") == "pixel" and not os.path.lexists(icon_link):
        link = work / "kvantum-link"
        link.symlink_to(STATE / "AtlasPixel")
        yield link, icon_link, None
    if not partial and (app.get("style") == "pixel" or app.get("restoreWidgets")) and not chooser.is_symlink():
        with captured(chooser, work, "kvantum") as (staged, before):
            if app.get("style") == "pixel":
                quest_widgets.choose("AtlasPixel", write=True, path=staged)
            elif quest_widgets.choose(path=staged) == "AtlasPixel":
                quest_widgets.choose(app.get("qtBefore"), write=True, path=staged)
            if staged.is_file():
                yield staged, chooser, (before,)

    editor = HOME / ".config/VSCodium/User/settings.json"
    if (editor.parent.is_dir() or request == "--font") and not editor.is_symlink():
        with captured(editor, work, "codium.json") as (staged, before):
            try:
                codium_settings.merge(staged, codium_settings.settings(rendered / "vscodium.json"), app)
            except ValueError:
                print(f"theme-apply: preserved invalid VSCodium settings at {editor}", file=sys.stderr)
            else:
                if staged.is_file():
                    if before is not None:
                        staged.chmod(before["mode"])
                    yield staged, editor, (before,)

    for index, (profile, zen) in enumerate(browser_profiles()):
        chrome = profile / "chrome/userChrome.css"
        if zen and not partial and not chrome.parent.is_symlink() and not os.path.lexists(chrome):
            css = work / f"zen-{index}.css"
            css.symlink_to(STATE / "zen-userchrome.css")
            yield css, chrome, (None,)
        user_js = profile / "user.js"
        if user_js.is_symlink() or (user_js.exists() and not user_js.is_file()):
            print(f"theme-apply: preserved existing configuration at {user_js}", file=sys.stderr)
        else:
            yield from browser_preferences(user_js, work, index, app["profile"]["fonts"], zen)

    legacy_motion = STATE / "motion-style"
    if legacy_motion.is_file() and not legacy_motion.is_symlink():
        yield None, legacy_motion, None
    for session in window_layout.EXTENSIONS:
        dest = window_layout.layout_path(session)
        if not dest.is_file() or dest.is_symlink():
            continue
        with captured(dest, work, dest.name) as (staged, before):
            saved = staged.read_text()
            updated = window_layout.migrate(session, saved)
            if updated != saved:
                staged.write_text(updated)
                yield staged, dest, (before,)

    # Publish the shell's appearance together, after the other generated files.
    app["paletteName"] = palette
    app["mode"] = (rendered / "mode").read_text().strip()
    for key, filename in (("colors", "palette.json"), ("motion", "motion.json"), ("cursor", "cursor.json")):
        app[key] = json.loads((rendered / filename).read_text())
    if (app["mode"] not in ("light", "dark") or not app["colors"].get("primary")
            or not app["motion"].get("semantic") or not app["profile"]["fonts"]["ui"]):
        raise ValueError("appearance snapshot is incomplete")
    app_path.write_text(json.dumps(app) + "\n")
    yield app_path, STATE / "appearance.json", None


def browser_preferences(user_js, work, index, fonts, zen):
    start = "// BEGIN Atlas desktop fonts"
    end = "// END Atlas desktop fonts"
    prefs = {"browser.display.use_document_fonts": 0}
    if zen:
        prefs["toolkit.legacyUserProfileCustomizations.stylesheets"] = True
    sans = fonts.get("body", fonts["ui"])
    for group in ("x-western", "x-central-euro", "x-cyrillic", "x-unicode", "x-baltic", "el", "tr"):
        prefs.update({f"font.default.{group}": "sans-serif", f"font.name.sans-serif.{group}": sans,
                      f"font.name.serif.{group}": fonts["heading"], f"font.name.monospace.{group}": fonts["mono"]})
    lines = [f"user_pref({json.dumps(key)}, {json.dumps(value)});" for key, value in prefs.items()]
    with captured(user_js, work, f"browser-{index}.js") as (staged, before):
        text = staged.read_text() if staged.is_file() else ""
        original = re.sub(rf"(?ms)^{re.escape(start)}\n.*?^{re.escape(end)}\n?", "", text).rstrip("\n")
        updated = "\n".join(([original] if original else []) + [start, *lines, end, ""])
        if updated != text:
            staged.write_text(updated)
            yield staged, user_js, (before,)


def apply(rendered, request, palette, remove_wallpaper, partial):
    STATE.mkdir(mode=0o700, parents=True, exist_ok=True)
    STATE.chmod(0o700)
    JOURNAL.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=JOURNAL.parent) as tmp:
        work = Path(tmp)
        backup = work / "backup"
        backup.mkdir(mode=0o700)
        entries = []
        sources = []
        with (backup / "files.tar").open("wb") as archive:
            with tarfile.open(fileobj=archive, mode="w") as files:
                for source, dest, expected in publication_files(rendered, work, request, palette, remove_wallpaper == "true", partial == "true"):
                    current = fingerprint(dest)
                    if expected is not None and current != expected[0]:
                        raise ValueError(f"concurrent edit before publication: {dest}")
                    after = fingerprint(source) if source is not None else None
                    if source is not None and after is None:
                        raise ValueError(f"staged theme file disappeared: {source}")
                    if current == after:
                        continue
                    if current and "hash" in current:
                        files.add(dest, arcname=str(len(entries)), recursive=False)
                        if fingerprint(dest) != current:
                            raise ValueError(f"concurrent edit while backing up {dest}")
                    entries.append({"dest": str(dest), "parent": str(dest.parent.resolve()),
                                    "before": current, "after": after})
                    sources.append(source)
            archive.flush()
            os.fsync(archive.fileno())

        if not entries:
            return
        with (backup / "manifest.json").open("w") as stream:
            json.dump(entries, stream)
            stream.flush()
            os.fsync(stream.fileno())
        (backup / "progress").touch()
        sync_directory(backup)
        backup.rename(JOURNAL)
        sync_directory(JOURNAL.parent)

        parents = set()
        with (JOURNAL / "progress").open("a") as progress:
            for index, (entry, source) in enumerate(zip(entries, sources)):
                dest = Path(entry["dest"])
                if str(dest.parent.resolve()) != entry["parent"] or fingerprint(dest) != entry["before"]:
                    raise ValueError(f"concurrent edit before publication: {dest}")
                progress.write(f"{index}\n")
                progress.flush()
                os.fsync(progress.fileno())
                if source is not None and "hash" in entry["after"]:
                    with source.open("rb") as content:
                        publish_file(content, dest, entry["after"], entry["before"])
                else:
                    publish_file(None, dest, entry["after"], entry["before"])
                parents.add(dest.parent)
        for parent in parents:
            sync_directory(parent)
        print("\n".join(entry["dest"] for entry in entries))


if __name__ == "__main__":
    try:
        command = sys.argv[1]
        if command == "apply":
            apply(Path(sys.argv[2]), *sys.argv[3:])
        elif command == "recover":
            sys.exit(recover())
        elif command == "finish" and JOURNAL.exists():
            finalize()
    except (OSError, ValueError) as error:
        sys.exit(f"theme-apply: {error}")
