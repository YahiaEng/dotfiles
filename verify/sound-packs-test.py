#!/usr/bin/env python3
"""Check bundled sound packs with FFmpeg and NumPy."""

import configparser
from dataclasses import dataclass
from itertools import combinations
import json
from pathlib import Path
import subprocess

import numpy as np


CUES = {
    "click": "button-pressed",
    "tick": "item-selected",
    "on": "power-plug",
    "off": "power-unplug",
    "launch": "window-new",
    "place": "window-move-end",
    "resize": "window-maximized",
    "confirm": "complete",
    "dismiss": "window-close",
    "notification": "message-new-instant",
    "undo": "edit-undo",
}
SYSTEM_THEMES = {"pixel": "pixel-quest", "macos": "atlas-macos", "windows": "atlas-windows"}
SAMPLE_RATE = 16_000
WINDOW = 512
HOP = 128
FFT_SIZE = 1024
SIMILARITY_LIMIT = 0.82


@dataclass(frozen=True)
class CueSignature:
    bands: np.ndarray
    duration: float
    short_rms_db: float


def signature(path):
    pcm = subprocess.check_output([
        "ffmpeg", "-nostdin", "-v", "error", "-xerror", "-i", str(path),
        "-ac", "1", "-ar", str(SAMPLE_RATE), "-f", "f32le", "-",
    ])
    samples = np.frombuffer(pcm, dtype="<f4")
    if not samples.size or not np.isfinite(samples).all() or np.max(np.abs(samples)) < 0.005:
        raise ValueError(f"Silent or invalid cue: {path}")

    # A short loud transient can be hidden by averaging across the entire clip.
    burst = SAMPLE_RATE // 20
    loudness_frames = np.lib.stride_tricks.sliding_window_view(np.pad(samples, burst // 2), burst)
    short_rms_db = 10 * np.log10(np.mean(loudness_frames[::SAMPLE_RATE // 100] ** 2, axis=1).max())
    active = np.flatnonzero(np.abs(samples) > np.max(np.abs(samples)) * 0.025)
    samples = samples[active[0]:active[-1] + 1]

    # Compare the order and duration of energy in logarithmic frequency bands.
    # Normalization removes gain. Leading/trailing silence cannot make a cue unique.
    padded = np.pad(samples, (WINDOW // 2, WINDOW // 2))
    frames = np.lib.stride_tricks.sliding_window_view(padded, WINDOW)[::HOP]
    spectrum = np.abs(np.fft.rfft(frames * np.hanning(WINDOW), n=FFT_SIZE))
    frequencies = np.fft.rfftfreq(FFT_SIZE, 1 / SAMPLE_RATE)
    edges = np.geomspace(75, 7600, 48)
    bands = np.stack([
        spectrum[:, (frequencies >= lo) & (frequencies < hi)].sum(axis=1)
        for lo, hi in zip(edges[:-1], edges[1:])
    ], axis=1) ** 0.5
    energy = np.linalg.norm(bands)
    if energy == 0:
        raise ValueError(f"No audible band energy: {path}")
    return CueSignature(bands / energy, len(samples) / SAMPLE_RATE, float(short_rms_db))


def similarity(first, second):
    # Accept up to 40 ms of onset drift when looking for near-duplicates.
    closest = 0.0
    for offset in range(-5, 6):
        left = first[max(offset, 0):]
        right = second[max(-offset, 0):]
        overlap = min(len(left), len(right))
        closest = max(closest, float((left[:overlap] * right[:overlap]).sum()))
    return closest


def check_packs(assets, profiles):
    mapping = json.loads((assets / "cues.json").read_text())
    if mapping.keys() != profiles:
        raise ValueError(f"Mismatch between cue packs and desktop manifests: {mapping.keys() ^ profiles}")
    failures = []
    comparisons = 0
    for profile, cues in mapping.items():
        if cues.keys() != CUES.keys():
            raise ValueError(f"{profile} cue mismatch: {cues.keys() ^ CUES.keys()}")
        signatures = {cue: signature(assets / relative) for cue, relative in cues.items()}
        if signatures["tick"].duration > 0.18:
            failures.append(f"{profile} navigation tick exceeds 180 ms")
        for cue, info in signatures.items():
            limit = -20 if cue == "notification" else -17
            if info.short_rms_db > limit:
                failures.append(f"{profile} {cue} exceeds {limit} dBFS short-window RMS ({info.short_rms_db:.1f})")
        scores = []
        for a, b in combinations(cues, 2):
            score = similarity(signatures[a].bands, signatures[b].bands)
            scores.append((score, a, b))
            if score >= SIMILARITY_LIMIT:
                failures.append(f"{profile} {a}/{b} is too similar ({score:.3f})")
        comparisons += len(scores)
        score, a, b = max(scores)
        print(f"{profile:14} {len(cues):2} cues, closest pair {a}/{b} ({score:.3f})")
    if failures:
        raise ValueError("\n".join(failures))
    print(f"{len(mapping)} packs, {sum(map(len, mapping.values()))} cues, {comparisons} pair comparisons passed")
    return mapping


def check_system_themes(assets, system_sounds, mapping):
    for profile, theme in SYSTEM_THEMES.items():
        directory = system_sounds / theme
        index = configparser.ConfigParser()
        index.read(directory / "index.theme")
        if index["Sound Theme"]["Directories"] != "stereo" or index["stereo"]["OutputProfile"] != "stereo":
            raise ValueError(f"Invalid system sound index for {theme}")
        stereo = directory / "stereo"
        expected = {f"{event}.oga" for event in CUES.values()}
        actual = {path.name for path in stereo.glob("*.og[ag]")}
        if actual != expected:
            raise ValueError(f"{theme} system events mismatch: {actual ^ expected}")
        for cue, event in CUES.items():
            if not (stereo / f"{event}.oga").samefile(assets / mapping[profile][cue]):
                raise ValueError(f"{theme} system event {event} must use the shell recording")
    print(f"{len(SYSTEM_THEMES)} system themes resolve to the corresponding Atlas cues")


if __name__ == "__main__":
    repository = Path(__file__).resolve().parents[1]
    desktops = repository / "theme-engine/.config/theme-engine/desktops"
    profiles = {sound for path in desktops.glob("*.json") for sound in json.loads(path.read_text())["sounds"]}
    package = repository / "quickshell"
    assets = package / ".config/quickshell/assets/sounds"
    mapping = check_packs(assets, profiles)
    check_system_themes(assets, package / ".local/share/sounds", mapping)
