"""Cuts the paper sounds of the menu from their recordings (GDD FRONT-08).

    python3 tools/menu_sounds.py <folder>

The folder holds the recordings listed in CREDITS.md as mono 44.1 kHz WAVs, named by their
number on freesound.org. Each cut rises and fades with the movement it belongs to: its
loudness is made even, then swells up to the moment the movement is at its strongest.
"""

import array
import math
import sys
import wave
from pathlib import Path

AUDIO = Path(__file__).resolve().parent.parent / "assets" / "audio" / "menu"
RATE = 44100
# The files are this many times louder than the levels below, to keep the quiet ends clean.
GAIN = 4
# A louder peak than this is rounded off.
CEILING = 0.25
# Under this many hertz there is only rumble. A phone cannot play the low part of a tap.
RUMBLE = 90
TAP_RUMBLE = 300

# name: recording, from (s), length (s), pace, loudest at (s), how even, most gain,
# level (dB), highest frequency (Hz), smoothing (ms)
CUTS = {
    "notebook_slide": ("154403", 0.18, 1.25, 0.9, 0.38, 0.55, 2.5, -34, 3600, 80),
    "cover_open": ("511699", 4.93, 0.95, 0.86, 0.42, 0.4, 6, -30, 5500, 40),
    "cover_close": ("511699", 1.42, 0.75, 0.9, 0.2, 0.4, 6, -30, 5000, 30),
    "photo_rustle": ("860359", 0, 0.19, 1, 0.09, 0.3, 2.5, -35, 6000, 15),
    "sticker_press": ("94644", 4.125, 0.22, 1, 0.05, 0, 1, -35, 5000, 15),
    "sticker_peel": ("252258", 0.03, 0.22, 1, 0.08, 0.3, 2.5, -37, 5500, 15),
}


def load(path):
    with wave.open(str(path)) as file:
        assert (file.getnchannels(), file.getframerate()) == (1, RATE), path
        return [v / 32768 for v in array.array("h", file.readframes(file.getnframes()))]


def average(values, width):
    """The mean around each value."""
    sums = [0]
    for value in values:
        sums.append(sums[-1] + value)
    half, end = width // 2, len(values)
    return [
        (sums[min(end, i + half)] - sums[max(0, i - half)])
        / (min(end, i + half) - max(0, i - half))
        for i in range(end)
    ]


def loudness(sound, milliseconds):
    width = int(milliseconds * RATE / 1000)
    squares = average([v * v for v in sound], width)
    return [math.sqrt(v) + 1e-7 for v in average(squares, width)]


def without_low(sound, frequency):
    share, low, high = 1 - math.exp(-2 * math.pi * frequency / RATE), 0, []
    for value in sound:
        low += share * (value - low)
        high.append(value - low)
    return high


def ease(share):
    return 0.5 - 0.5 * math.cos(math.pi * max(0, min(1, share)))


def cut(source, start, length, pace, peak, even, most, level, top, smoothing, is_tap):
    count = int(length * RATE)
    sound = []
    for i in range(count):
        at = start * RATE + i * pace
        k, between = int(at), at % 1
        is_inside = k + 1 < len(source)
        sound.append(source[k] * (1 - between) + source[k + 1] * between if is_inside else 0)
    if is_tap:
        sound = without_low(without_low(sound, TAP_RUMBLE), TAP_RUMBLE)
    sound = without_low(sound, RUMBLE)
    share, kept = 1 - math.exp(-2 * math.pi * top / RATE), 0
    for i, value in enumerate(sound):
        kept += share * (value - kept)
        sound[i] = kept
    heard = loudness(sound, smoothing)
    loudest = max(heard)
    gains = [min(most, (loudest / v) ** even) for v in heard]
    gains = average(gains, int(smoothing * RATE / 1000))
    for i, gain in enumerate(gains):
        t = i / RATE
        sound[i] *= gain * (ease(t / peak) if t < peak else ease((length - t) / (length - peak)))
    strongest = math.sqrt(max(average([v * v for v in sound], RATE // 20)))
    sound = [v * 10 ** (level / 20) / strongest for v in sound]
    return [GAIN * CEILING * math.tanh(v / CEILING) for v in sound]


def main():
    AUDIO.mkdir(parents=True, exist_ok=True)
    for name, (recording, *shape) in CUTS.items():
        source = load(Path(sys.argv[1]) / f"{recording}.wav")
        sound = cut(source, *shape, is_tap=name == "sticker_press")
        with wave.open(str(AUDIO / f"{name}.wav"), "wb") as file:
            file.setnchannels(1)
            file.setsampwidth(2)
            file.setframerate(RATE)
            file.writeframes(array.array("h", [int(v * 32767) for v in sound]).tobytes())


if __name__ == "__main__":
    main()
