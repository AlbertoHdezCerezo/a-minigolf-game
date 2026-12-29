"""Makes the sounds of the soundscapes that come from no recording (GDD ARC-36).

    uv run --no-project --with numpy --with scipy python tools/soundscape_sounds.py

An instrument is a few short notes and a few long tones, each with its echo already in it,
named by its MIDI number. The game plays the pitches in between from the nearest file, so
they are STEP semitones apart. The same numbers come out every time.
"""

import wave
from pathlib import Path

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter

AUDIO = Path(__file__).resolve().parent.parent / "assets" / "audio"
RATE = 22050
# The tones hold nothing above 1500 Hz, so half the rate keeps all of them.
TONE_RATE = 11025
STEP = 4
ECHO_SECONDS = 4.5
NOTE_SECONDS = 5.5
TONE_SECONDS = 17.25
# How loud the files are, so that a soundscape's volumes stay between 0 and 1.
GAIN = 2.66


def frequency(note):
    return 440 * 2 ** ((note - 69) / 12)


def save(path, sound, rate):
    path.parent.mkdir(parents=True, exist_ok=True)
    assert np.abs(sound).max() < 1, f"{path.name} is too loud"
    with wave.open(str(path), "wb") as file:
        file.setnchannels(sound.shape[1])
        file.setsampwidth(2)
        file.setframerate(rate)
        file.writeframes((sound * 32767).round().astype("<i2").tobytes())


def echo(rate):
    """Noise that dies away and grows darker: the echo of a large soft room."""
    random = np.random.default_rng(7)
    length = int(ECHO_SECONDS * rate)
    left = 1 - np.arange(length) / length
    sides = []
    for _ in range(2):
        noise = random.uniform(-1, 1, length)
        held, side = 0.0, np.zeros(length)
        for i in range(length):
            held += (0.07 + 0.28 * left[i]) * (noise[i] - held)
            side[i] = held * left[i] ** 3
        sides.append(side)
    sound = np.stack(sides, 1)
    return sound * 0.00125 * 44100 / rate / np.sqrt((sound**2).mean())


def in_room(sound, room, rate):
    sound = lfilter(*butter(2, 3200 / (rate / 2)), sound, axis=0)
    dry = np.pad(sound, ((0, len(room) - 1), (0, 0)))
    wet = np.stack([fftconvolve(sound[:, c], room[:, c]) for c in range(2)], 1)
    return 0.45 * dry + wet


def cut(sound, seconds, rate):
    """The first seconds of a sound, dying away over the last one and a half."""
    sound = sound[: int(seconds * rate)].copy()
    end = int(1.5 * rate)
    sound[-end:] *= np.linspace(1, 0, end)[:, None] ** 2
    return sound


def harp_note(note, random):
    """A string plucked with the flesh of the finger: a burst of noise going round a loop as
    long as its wave, dark, and rising slowly enough that no pluck is heard."""
    period = RATE / frequency(note)
    whole = int(period - 0.5)
    part = period - 0.5 - whole
    string = np.zeros(int(3.5 * RATE))
    held = 0.0
    for i in range(whole):
        held += 0.25 * (random.uniform(-1, 1) - held)
        string[i] = held
    string[:whole] -= string[:whole].mean()
    for i in range(whole + 2, len(string)):
        near = string[i - whole] + string[i - whole - 1]
        far = string[i - whole - 1] + string[i - whole - 2]
        string[i] += 0.498 * ((1 - part) * near + part * far)
    string = lfilter(*butter(2, 900 / (RATE / 2)), string)
    time = np.arange(len(string)) / RATE
    string *= np.sin(np.minimum(time / 0.12, 1) * np.pi / 2) ** 2
    string /= np.abs(string).max()
    string *= np.where(time < 2.5, 1, np.exp((2.5 - time) / 0.4))
    side = random.uniform(0.3, 0.7) * np.pi / 2
    return 0.13 * string[:, None] * np.array([[np.cos(side), np.sin(side)]])


def soft_tone(note):
    """Two soft waves a little out of tune, an octave up, that rise and die away slowly."""
    time = np.arange(int(TONE_SECONDS * TONE_RATE)) / TONE_RATE
    tone = np.zeros(len(time))
    for cents in (-5, 4):
        pitch = frequency(note + 12) * 2 ** (cents / 1200)
        for k in (1, 3, 5):
            if pitch * k < TONE_RATE / 2:
                height = 8 / np.pi**2 * (-1) ** ((k - 1) // 2) / k**2
                tone += height * np.sin(2 * np.pi * pitch * k * time)
    tone = lfilter(*butter(2, 1500 / (TONE_RATE / 2)), tone)
    tone *= 0.035 * np.interp(time / time[-1], [0, 0.4, 1], [0, 1, 0])
    return np.stack([tone, tone], 1)


def make_harp():
    folder = AUDIO / "instruments" / "harp"
    random = np.random.default_rng(7)
    room = echo(RATE)
    for note in range(48, 73, STEP):
        sound = cut(in_room(harp_note(note, random), room, RATE), NOTE_SECONDS, RATE)
        save(folder / f"note_{note}.wav", GAIN * sound, RATE)
    room = echo(TONE_RATE)
    for note in range(48, 73, STEP):
        sound = cut(in_room(soft_tone(note), room, TONE_RATE), TONE_SECONDS, TONE_RATE)
        save(folder / f"tone_{note}.wav", GAIN * sound, TONE_RATE)


def make_wind():
    """Low and high noise that swell a little, in slow gusts: more would sound like waves."""
    random = np.random.default_rng(7)
    length = 24 * RATE
    pitches = np.fft.rfftfreq(length, 1 / RATE)
    turn = 2 * np.pi * np.arange(length) / length
    gust = 0.7 + 0.12 * np.sin(turn) + 0.06 * np.sin(3 * turn + 1)

    def noise(shape):
        phases = np.exp(2j * np.pi * random.random(pitches.size))
        sound = np.fft.irfft(np.where(pitches > 0, shape, 0) * phases, length)
        return sound / sound.std()

    low = pitches / (pitches + 120) / (1 + (pitches / 500) ** 2)
    high = (pitches / 1500) ** 2 / (1 + (pitches / 2500) ** 4)
    wind = np.stack([noise(low) * gust + 0.35 * noise(high) * gust**2 for _ in range(2)], 1)
    save(AUDIO / "recordings" / "garden_wind.wav", 0.7 * wind / np.abs(wind).max(), RATE)


make_harp()
make_wind()
