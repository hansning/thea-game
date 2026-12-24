#!/usr/bin/env python3
"""tools/make_music.py: plays Thea's music on a sampled piano and saves it.

    python3 tools/make_music.py [output folder]     (default: assets/sounds)

Hans's direction (2026-12-24): slow, soft piano with long gaps. The notes are written out
below, so a tune can be changed by editing its list. The piano is a real one, the Salamander
Grand Piano by Alexander Holm (CC BY 3.0, credit in CREDITS.md): only its two quietest
layers are used, with the bright edge taken off so it sounds like felt. Its samples are
downloaded to build/piano/ the first time and don't go in the repo. Needs numpy and ffmpeg.
"""
import os, subprocess, sys, tarfile, urllib.request
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_sounds import RATE, noise, save, seconds

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
LAYERS = (3, 5)                                   # of 16; higher = struck harder
URL = "https://registry.npmjs.org/@audio-samples/piano-velocity%d/-/piano-velocity%d-1.0.5.tgz"
NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
rng = np.random.default_rng(7)
loaded = {}


def sample(layer, midi):
    """The piano's own recording of a note (it has every third key)."""
    if (layer, midi) not in loaded:
        folder = os.path.join(HERE, "build", "piano", str(layer))
        if not os.path.isdir(folder):
            os.makedirs(folder)
            tgz = folder + ".tgz"
            urllib.request.urlretrieve(URL % (layer, layer), tgz)
            with tarfile.open(tgz) as t:
                for m in t.getmembers():
                    if m.name.endswith(".ogg"):
                        m.name = os.path.basename(m.name)
                        t.extract(m, folder, filter="data")
        name = "%s%dv%d.ogg" % (NAMES[midi % 12], midi // 12 - 1, layer)
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(folder, name), "-f", "f32le", "-ac", "1",
                              "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
        loaded[layer, midi] = np.frombuffer(raw, "f4").astype(float)
    return loaded[layer, midi]


def key(midi, loud):
    """One soft piano note, rung out."""
    near = min(range(21, 109, 3), key=lambda k: abs(k - midi))
    s = sample(LAYERS[1] if loud > 0.75 else LAYERS[0], near)
    s = s / np.abs(s).max()
    if near != midi:                              # slide a neighbour a semitone up or down
        s = np.interp(np.arange(0, len(s) - 1, 2 ** ((midi - near) / 12)), np.arange(len(s)), s)
    s = s[:int(11 * RATE)]
    f = np.fft.rfftfreq(len(s), 1 / RATE)
    s = np.fft.irfft(np.fft.rfft(s) / (1 + (f / (1300 + 1100 * loud)) ** 2), len(s))    # felt
    return loud * s * np.minimum(1, (len(s) - np.arange(len(s))) / (2 * RATE))


def pad(notes, length):
    """A warm held chord that breathes in and out, like a bowed string far away."""
    t = seconds(length)
    out = np.zeros(len(t))
    for m in notes:
        hz = 440 * 2 ** ((m - 69) / 12)
        for off in (-0.35, 0, 0.4):               # three voices a hair apart, so it shimmers
            for k, a in ((1, 1), (2, 0.28), (3, 0.08)):
                out += a * np.sin(2 * np.pi * (hz + off) * k * t + rng.uniform(0, 6.28)) / len(notes)
    return out * np.sin(np.pi * t / length) ** 1.3


def piece(bars, end):
    """bars: (seconds long, left-hand notes, chord notes, melody [(when, note, loudness)], pad notes).
    Left hand and chord are rolled gently; no two notes land exactly together."""
    total = sum(b[0] for b in bars) + end
    dry, far = np.zeros(int(total * RATE)), np.zeros(int(total * RATE))

    def put(where, at, s):
        i = max(0, int(at * RATE))
        s = s[:len(where) - i]
        where[i:i + len(s)] += s

    now = 0.4
    for length, low, chord, melody, warm in bars:
        for i, m in enumerate(low):
            put(dry, now + i * 0.42 + rng.uniform(0, .03), key(m, 0.5 - 0.05 * i))
        for i, m in enumerate(chord):
            put(dry, now + 0.95 + i * 0.16 + rng.uniform(0, .03), key(m, 0.34))
        for at, m, loud in melody:
            put(dry, now + at + rng.uniform(-.03, .05), key(m, loud))
        put(far, now - 0.3, 0.055 * pad(warm, length + 3.5))
        now += length
    tail = noise(3.6, 180, 2200) * np.exp(-seconds(3.6) * 1.7)      # a big soft room
    n = len(dry) + len(tail)
    echo = np.fft.irfft(np.fft.rfft(dry + far, n) * np.fft.rfft(tail, n), n)[:len(dry)]
    echo *= np.sqrt((dry ** 2).mean() / (echo ** 2).mean())
    out = dry + far + 0.5 * echo
    t = np.arange(len(out)) / RATE
    return out * np.clip((total - t) / 4, 0, 1)


# "Going home": F major, about 95 seconds, for the opening's five paintings. A three-note call (up a
# fifth, then a step) comes back a little higher each time, and is left unfinished until the end.
def going_home():
    return piece([
        (7.8, (41, 48), (57, 64), [(2.6, 72, .7), (3.9, 79, .8)], (41, 53, 60)),
        (7.6, (40, 55), (60,), [(1.8, 76, .7), (4.6, 74, .55)], (45, 52, 60)),
        (7.8, (38, 53), (57, 64), [(2.6, 72, .65), (4.2, 69, .5)], (38, 53, 57)),
        (8.8, (34, 50), (57,), [(3.0, 74, .6)], (46, 53, 57)),
        (7.6, (41, 48), (57, 64), [(2.4, 72, .7), (3.6, 79, .8), (5.4, 81, .85)], (41, 53, 60)),
        (7.4, (40, 55), (64,), [(1.8, 79, .7), (3.6, 76, .6), (5.2, 72, .5)], (48, 55, 64)),
        (7.6, (38, 57), (60, 65), [(2.4, 77, .75), (3.8, 76, .65), (5.0, 69, .5)], (50, 57, 65)),
        (8.4, (43, 50), (58, 65), [(2.8, 69, .55), (4.6, 74, .6)], (43, 58, 62)),
        (7.4, (34, 53), (57, 60), [(2.0, 72, .7), (3.2, 74, .75), (4.8, 81, .85)], (46, 53, 62)),
        (7.2, (45, 53), (60,), [(2.0, 79, .7), (4.4, 72, .5)], (45, 53, 60)),
        (8.4, (36, 55), (60, 65), [(2.8, 67, .5), (5.0, 69, .5)], (48, 55, 65)),
        (4.0, (41, 48), (57, 60), [(2.2, 72, .6), (3.4, 77, .7)], (41, 53, 60)),
    ], 8)


# "First light": G major, about 50 seconds, heard now and then on the farm.
def first_light():
    return piece([
        (6.4, (43, 50), (59,), [(1.8, 74, .65), (2.5, 78, .6), (4.0, 76, .6)], (43, 55, 62)),
        (6.8, (40, 52), (59, 62), [(2.4, 71, .55)], (52, 59, 62)),
        (6.4, (36, 55), (64,), [(1.8, 74, .65), (2.5, 78, .65), (3.9, 83, .75)], (48, 55, 64)),
        (7.4, (38, 54), (57, 64), [(2.6, 81, .6), (4.2, 76, .5)], (50, 57, 64)),
        (6.4, (36, 52), (59,), [(1.8, 79, .7), (3.0, 78, .6), (4.4, 74, .55)], (48, 59, 64)),
        (7.0, (45, 52), (60, 67), [(2.8, 71, .5)], (45, 52, 60)),
        (3.6, (43, 50), (59, 66), [(2.4, 74, .55)], (43, 55, 62)),
    ], 8)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "assets", "sounds")
    for name, make in (("going_home", going_home), ("first_light", first_light)):
        s = make()
        save(s, .7, 2, os.path.join(out, name + ".ogg"))
        print("%-12s %5.1f s" % (name, len(s) / RATE))
