#!/usr/bin/env python3
"""Recognize a standalone Super tap through Niri's accessibility interface."""

from gi.repository import Gio, GLib


BUS_NAME = "org.freedesktop.a11y.Manager"
PATH = "/org/freedesktop/a11y/Manager"
INTERFACE = "org.freedesktop.a11y.KeyboardMonitor"
SUPER = (0xFFEB, 0xFFEC)
# Shift, Control, Alt, Mod3 and AltGr. Caps Lock and Num Lock can be set.
OTHER_MODIFIERS = 0xAD
SUPER_MASK = 0x40
MAX_TAP_US = 350_000


class SuperTap:
    def __init__(self):
        self.armed = None
        self.pressed_at = 0
        self.subscription = None

    def start(self, connection, _name, owner):
        self.subscription = connection.signal_subscribe(
            owner, INTERFACE, "KeyEvent", PATH, None, Gio.DBusSignalFlags.NONE, self.key_event
        )
        connection.call_sync(
            owner, PATH, INTERFACE, "WatchKeyboard", None, None, Gio.DBusCallFlags.NONE, 2000
        )

    def stop(self, connection, _name):
        self.armed = None
        if self.subscription is not None:
            connection.signal_unsubscribe(self.subscription)
            self.subscription = None

    def key_event(self, _connection, _sender, _path, _interface, _signal, parameters):
        released, modifiers, keysym, _, _ = parameters.unpack()
        if not released:
            if keysym in SUPER and not modifiers & (OTHER_MODIFIERS | SUPER_MASK):
                self.armed = keysym
                self.pressed_at = GLib.get_monotonic_time()
            else:
                self.armed = None
        elif self.armed is not None:
            if keysym == self.armed and GLib.get_monotonic_time() - self.pressed_at <= MAX_TAP_US:
                Gio.Subprocess.new(
                    ["qs", "ipc", "call", "launcher", "toggleHome"],
                    Gio.SubprocessFlags.STDOUT_SILENCE | Gio.SubprocessFlags.STDERR_SILENCE,
                )
            self.armed = None


if __name__ == "__main__":
    watcher = SuperTap()
    Gio.bus_watch_name(Gio.BusType.SESSION, BUS_NAME, Gio.BusNameWatcherFlags.NONE, watcher.start, watcher.stop)
    GLib.MainLoop().run()
