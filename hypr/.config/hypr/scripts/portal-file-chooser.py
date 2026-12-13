#!/usr/bin/env python3
"""Open a file or directory through the session's FileChooser portal."""

import argparse
import json
import os
import signal
import sys
import uuid

from gi.repository import Gio, GLib, GLibUnix


DESTINATION = "org.freedesktop.portal.Desktop"
DESKTOP = "/org/freedesktop/portal/desktop"
CHOOSER = "org.freedesktop.portal.FileChooser"
REQUEST = "org.freedesktop.portal.Request"


def choose(args):
    bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
    loop = GLib.MainLoop()
    token = "atlas_" + uuid.uuid4().hex
    sender = bus.get_unique_name()[1:].replace(".", "_")
    handle = f"{DESKTOP}/request/{sender}/{token}"
    result = {"status": "unavailable"}

    options = {"handle_token": GLib.Variant("s", token),
               "directory": GLib.Variant("b", args.directory)}
    folder = os.path.abspath(os.path.expanduser(args.start or "~"))
    while not os.path.isdir(folder) and folder != "/":
        folder = os.path.dirname(folder)
    options["current_folder"] = GLib.Variant("ay", os.fsencode(folder) + b"\0")
    if args.pattern and not args.directory:
        filters = [(args.label, [(0, pattern) for pattern in args.pattern])]
        options["filters"] = GLib.Variant("a(sa(us))", filters)

    def response(connection, sender_name, path, interface, member, parameters):
        if path != handle:
            return
        code, values = parameters.unpack()
        if code == 1:
            result["status"] = "cancelled"
        elif code == 0 and values.get("uris"):
            path = Gio.File.new_for_uri(values["uris"][0]).get_path()
            if path is not None:
                result.update(status="accepted", path=path)
        loop.quit()

    def cancel():
        bus.call(DESTINATION, handle, REQUEST, "Close", None, None,
                 Gio.DBusCallFlags.NO_AUTO_START, 1000, None, None)
        bus.flush_sync(None)
        loop.quit()
        return GLib.SOURCE_REMOVE

    bus.signal_subscribe(DESTINATION, REQUEST, "Response", None, None,
                         Gio.DBusSignalFlags.NONE, response)
    GLibUnix.signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, cancel)
    reply = bus.call_sync(DESTINATION, DESKTOP, CHOOSER, "OpenFile",
                          GLib.Variant("(ssa{sv})", ("", args.title, options)),
                          GLib.VariantType.new("(o)"), Gio.DBusCallFlags.NONE, 5000, None)
    handle, = reply.unpack()

    def portal_closed(*_):
        loop.quit()

    Gio.bus_watch_name_on_connection(bus, DESTINATION, Gio.BusNameWatcherFlags.NONE,
                                     None, portal_closed)
    loop.run()
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("title")
    parser.add_argument("start")
    parser.add_argument("label")
    parser.add_argument("pattern", nargs="*")
    parser.add_argument("--directory", action="store_true")
    try:
        print(json.dumps(choose(parser.parse_args())))
    except GLib.Error as error:
        print(error.message, file=sys.stderr)
        print(json.dumps({"status": "unavailable"}))
