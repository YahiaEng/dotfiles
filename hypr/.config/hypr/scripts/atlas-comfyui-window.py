#!/usr/bin/env python3
"""Open the local ComfyUI frontend in a dedicated desktop window."""

import os
from pathlib import Path
from urllib.parse import urlsplit

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("WebKit2", "4.1")
from gi.repository import Gio, GLib, Gtk, WebKit2


APP_ID = "io.github.yahiaeng.AtlasComfyUI"
ORIGIN = "http://127.0.0.1:8188"


def decide_navigation(view, decision, kind):
    if kind == WebKit2.PolicyDecisionType.RESPONSE:
        if decision.is_mime_type_supported():
            return False
        decision.download()
        return True

    action = decision.get_navigation_action()
    uri = action.get_request().get_uri()
    address = urlsplit(uri)
    local = f"{address.scheme}://{address.netloc}" == ORIGIN
    if kind == WebKit2.PolicyDecisionType.NAVIGATION_ACTION and (
        local or address.scheme in ("blob", "data", "about")
    ):
        return False

    decision.ignore()
    if local:
        view.load_uri(uri)
    elif action.is_user_gesture() and address.scheme in ("http", "https"):
        try:
            Gio.AppInfo.launch_default_for_uri(uri, None)
        except GLib.Error as error:
            print(error.message)
    return True


def choose_download_path(download, filename, window):
    chooser = Gtk.FileChooserNative.new(
        "Save from ComfyUI", window, Gtk.FileChooserAction.SAVE, "_Save", "_Cancel"
    )
    directory = GLib.get_user_special_dir(GLib.UserDirectory.DIRECTORY_DOWNLOAD)
    chooser.set_current_folder(directory or str(Path.home()))
    chooser.set_current_name(Path(filename).name)
    chooser.set_do_overwrite_confirmation(True)
    try:
        if chooser.run() == Gtk.ResponseType.ACCEPT:
            download.set_allow_overwrite(True)
            download.set_destination(Path(chooser.get_filename()).as_uri())
        else:
            download.cancel()
    finally:
        chooser.destroy()
    return True


def activate(app):
    if app.get_active_window():
        app.get_active_window().present()
        return

    data_home = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    cache_home = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache")
    storage = WebKit2.WebsiteDataManager(
        base_data_directory=str(data_home / "atlas-comfyui/window"),
        base_cache_directory=str(cache_home / "atlas-comfyui/window"),
    )
    context = WebKit2.WebContext.new_with_website_data_manager(storage)
    window = Gtk.ApplicationWindow(application=app, title="ComfyUI")
    window.set_default_size(1280, 820)
    view = WebKit2.WebView.new_with_context(context)
    view.connect("decide-policy", decide_navigation)
    context.connect(
        "download-started",
        lambda _, download: download.connect("decide-destination", choose_download_path, window),
    )
    window.add(view)
    window.show_all()
    view.load_uri(ORIGIN)


if __name__ == "__main__":
    GLib.set_prgname(APP_ID)
    app = Gtk.Application(application_id=APP_ID)
    app.connect("activate", activate)
    raise SystemExit(app.run())
