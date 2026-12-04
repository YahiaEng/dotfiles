"""Send evdev key presses with a standard US keymap to an isolated Wayland seat."""

import array
import os
import socket
import struct
import subprocess
import time


def words(*values):
    return struct.pack("=" + "I" * len(values), *values)


def string(text):
    data = text.encode() + b"\0"
    return words(len(data)) + data.ljust((len(data) + 3) // 4 * 4, b"\0")


class Keyboard:
    keys = {
        "Super": 125,
        "Ctrl": 29,
        "Alt": 56,
        "Shift": 42,
        "C": 46,
        "Escape": 1,
        "Space": 57,
        "Comma": 51,
        "D": 32,
        "N": 49,
        "Tab": 15,
        "Down": 108,
        "Return": 28,
        "Print": 99,
        **{str(n): n + 1 for n in range(1, 7)},
    }
    mods = {"Super": 64, "Ctrl": 4, "Alt": 8, "Shift": 1}

    def __init__(self, path):
        self.sock = socket.socket(socket.AF_UNIX)
        self.sock.settimeout(3)
        self.sock.connect(str(path))
        self.send(1, 1, words(2))  # wl_display.get_registry
        self.send(1, 0, words(3))  # wl_display.sync
        globals_ = {}
        while True:
            obj, header = struct.unpack("II", self.read(8))
            body = self.read((header >> 16) - 8)
            if obj == 2 and header & 65535 == 0:
                name, length = struct.unpack("II", body[:8])
                globals_[body[8 : 8 + length - 1].decode()] = name
            if obj == 3:
                break
        for interface, obj in [("wl_seat", 4), ("zwp_virtual_keyboard_manager_v1", 5)]:
            self.send(2, 0, words(globals_[interface]) + string(interface) + words(1, obj))
        self.send(5, 0, words(4, 6))
        keymap = subprocess.check_output(["xkbcli", "compile-keymap", "--layout", "us"]) + b"\0"
        fd = os.memfd_create("atlas-test-keymap")
        try:
            os.write(fd, keymap)
            self.send(6, 0, words(1, len(keymap)), fd)
        finally:
            os.close(fd)
        time.sleep(0.1)

    def read(self, count):
        data = bytearray()
        while len(data) < count:
            part = self.sock.recv(count - len(data))
            if not part:
                raise EOFError("Wayland compositor disconnected")
            data.extend(part)
        return data

    def send(self, obj, op, payload, fd=None):
        packet = words(obj, (len(payload) + 8) << 16 | op) + payload
        ancillary = [] if fd is None else [(socket.SOL_SOCKET, socket.SCM_RIGHTS, array.array("i", [fd]))]
        self.sock.sendmsg([packet], ancillary)

    def chord(self, chord):
        mask = 0
        keys = chord.split("+")
        for pressed, sequence in [(1, keys), (0, reversed(keys))]:
            for key in sequence:
                self.send(6, 1, words(int(time.monotonic() * 1000) % 2**32, self.keys[key], pressed))
                if key in self.mods:
                    mask = mask | self.mods[key] if pressed else mask & ~self.mods[key]
                    self.send(6, 2, words(mask, 0, 0, 0))
                time.sleep(0.045)
