#!/usr/bin/env python3
"""Read the same PulseAudio objects used by the full mixer."""
import ctypes as C
import json
import subprocess
import sys
import time


def pulse(*args):
    return subprocess.check_output(
        ["pactl", "--format=json", *args], text=True, stderr=subprocess.PIPE, timeout=4,
    )


def optional_message(path, message):
    try:
        return json.loads(pulse("send-message", path, message))
    except (subprocess.SubprocessError, ValueError):
        return None


def snapshot():
    state = {key: json.loads(pulse("list", key)) for key in (
        "sinks", "sources", "sink-inputs", "source-outputs", "cards",
    )}
    for key in ("sink", "source"):
        state[f"default-{key}"] = pulse(f"get-default-{key}").strip()
    for card in state["cards"]:
        path = f"/card/{card['name']}"
        card["profile_lock"] = optional_message(path, "get-profile-sticky")
        if card["name"].startswith("bluez_card."):
            card["codecs"] = optional_message(path + "/bluez", "list-codecs")
            card["codec"] = optional_message(path + "/bluez", "get-codec")
    return state


def stop_stream(kind, index):
    callback_type = C.CFUNCTYPE(None, C.c_void_p, C.c_int, C.c_void_p)
    lib = C.CDLL("libpulse.so.0")

    def method(name, result, *parameters):
        fn = getattr(lib, "pa_" + name)
        fn.restype, fn.argtypes = result, parameters
        return fn

    pointer = C.c_void_p
    loop = method("mainloop_new", pointer)()
    if not loop:
        raise ValueError("Could not allocate the audio connection.")
    context = method("context_new", pointer, pointer, C.c_char_p)(
        method("mainloop_get_api", pointer, pointer)(loop), b"Atlas Audio Settings",
    )
    iterate = method("mainloop_iterate", C.c_int, pointer, C.c_int, pointer)
    state = method("context_get_state", C.c_int, pointer)
    deadline = time.monotonic() + 4

    def pump():
        if time.monotonic() >= deadline or iterate(loop, 0, None) < 0:
            raise ValueError("The audio server did not respond.")
        time.sleep(0.008)

    try:
        if not context:
            raise ValueError("Could not allocate the audio connection.")
        if method("context_connect", C.c_int, pointer, C.c_char_p, C.c_int, pointer)(
            context, None, 0, None,
        ) < 0:
            raise ValueError("Could not connect to the audio server.")
        while state(context) < 4:  # PA_CONTEXT_READY
            pump()
        if state(context) != 4:
            raise ValueError("Could not connect to the audio server.")
        result = []

        @callback_type
        def done(_context, success, _data):
            result.append(success)

        fn = method("context_kill_" + kind.replace("-", "_"), pointer, pointer, C.c_uint32, callback_type, pointer)
        request = fn(context, index, done, None)
        if not request:
            raise ValueError("The audio server could not end that stream.")
        try:
            while not result:
                pump()
            if not result[0]:
                raise ValueError("The audio server rejected the stream termination.")
        finally:
            method("operation_unref", None, pointer)(request)
    finally:
        if context:
            method("context_unref", None, pointer)(context)
        method("mainloop_free", None, pointer)(loop)


try:
    if len(sys.argv) == 4 and sys.argv[1] == "stop" and sys.argv[2] in ("sink-input", "source-output"):
        index = int(sys.argv[3])
        if not 0 <= index < 2**32:
            raise ValueError("Invalid stream index.")
        stop_stream(sys.argv[2], index)
    elif len(sys.argv) == 1:
        print(json.dumps(snapshot()))
    else:
        raise ValueError("Invalid audio control request.")
except (OSError, subprocess.SubprocessError, ValueError) as error:
    detail = getattr(error, "stderr", None) or str(error)
    print(detail.strip(), file=sys.stderr)
    sys.exit(1)
