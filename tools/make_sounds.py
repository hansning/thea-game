#!/usr/bin/env python3
"""tools/make_sounds.py: makes Thea's first sounds and her opening tune from scratch.

    python3 tools/make_sounds.py [output folder]     (default: assets/sounds)

Nothing is recorded or downloaded: every sound is built from noise and plain tones, so
they belong to this project. Any of them can be replaced later by a real recording
with the same file name. Needs numpy and ffmpeg.
"""
import os, subprocess, sys, tempfile, wave
import numpy as np

RATE = 44100
rng = np.random.default_rng(24)          # the same "random" noise every time


# --- Building blocks ---------------------------------------------------------
def seconds(n):
    return np.arange(int(n * RATE)) / RATE


def noise(length, low, high, tilt=0.0):
    """Hiss kept between two pitches (Hz). It loops without a click. tilt < 0 = darker."""
    n = int(length * RATE)
    f = np.fft.rfftfreq(n, 1 / RATE)
    spec = rng.normal(size=len(f)) + 1j * rng.normal(size=len(f))
    shape = 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    out = np.fft.irfft(spec * shape * (np.maximum(f, 20) / 1000) ** tilt, n)
    return out / np.abs(out).max()


def hit(length, attack, fade):
    """A quick rise, then a fade: the shape of a knock or a step."""
    t = seconds(length)
    return np.minimum(1, t / attack) * np.exp(-t / fade) * np.minimum(1, (length - t) / 0.01)


def swell(length, power=1.0):
    return np.sin(np.pi * seconds(length) / length) ** power


def mix(length, *parts):
    """Lays sounds over each other. Each part is (start in seconds, loudness, sound)."""
    out = np.zeros(int(length * RATE))
    for at, loud, s in parts:
        i = int(at * RATE)
        s = s[:max(0, len(out) - i)]
        out[i:i + len(s)] += loud * s
    return out


def room(s, wet=0.25, length=1.6, dark=2600):
    """A soft echo, as if there's space around the sound."""
    tail = noise(length, 150, dark) * np.exp(-seconds(length) * 4 / length)
    n = len(s) + len(tail)
    echo = np.fft.irfft(np.fft.rfft(s, n) * np.fft.rfft(tail, n), n)
    echo *= np.abs(s).max() / (np.abs(echo).max() + 1e-9)
    return np.concatenate([s, np.zeros(len(tail))]) + wet * echo


def whistle(points, length, wobble=0.0):
    """A bird-like whistle: points are (time, Hz) and the pitch slides between them."""
    t = seconds(length)
    hz = np.interp(t, [p[0] for p in points], [p[1] for p in points])
    hz = hz * (1 + wobble * np.sin(2 * np.pi * 28 * t))
    turn = 2 * np.pi * np.cumsum(hz) / RATE
    return (np.sin(turn) + 0.06 * np.sin(2 * turn)) * np.minimum(1, t / 0.02) * np.minimum(1, (length - t) / 0.04)


# --- The place: wind and early-spring birds ----------------------------------
def wind():
    length = 24.0
    t = seconds(length)
    turn = 2 * np.pi * t / length        # whole turns only, so the end meets the start
    gust = 0.55 + 0.25 * np.sin(2 * turn + 1) + 0.2 * np.sin(5 * turn)
    grass = np.clip(0.4 + 0.35 * np.sin(3 * turn) + 0.25 * np.sin(7 * turn + 2), 0, 1)
    return gust * noise(length, 90, 480, -0.7) + 0.16 * grass * noise(length, 1800, 5200, -0.3)


def chickadee():
    # Black-capped chickadee's spring song, "fee-bee": two clear whistles, the second lower and dipped.
    s = mix(1.3, (0.05, 1, whistle([(0, 4050), (0.38, 3900)], 0.38)),
            (0.52, 0.85, whistle([(0, 3420), (0.19, 3400)], 0.2)), (0.75, 0.8, whistle([(0, 3400), (0.22, 3380)], 0.22)))
    return room(s, 0.3, 1.0, 6000)


def dove():
    # Mourning dove: "coo-OO-oo, oo, oo".
    s = mix(3.6, (0.05, 0.6, whistle([(0, 430), (0.3, 480)], 0.32)),
            (0.36, 1.0, whistle([(0, 520), (0.12, 690), (0.5, 500)], 0.55)),
            (1.25, 0.8, whistle([(0, 460), (0.5, 445)], 0.5)), (2.0, 0.75, whistle([(0, 455), (0.5, 440)], 0.5)),
            (2.75, 0.65, whistle([(0, 450), (0.5, 435)], 0.5)))
    return room(s, 0.35, 1.2, 1500)


# --- Thea's feet -------------------------------------------------------------
def step(kind):
    tune = rng.uniform(0.9, 1.1)          # no two steps are quite alike
    if kind == "grass":
        return mix(0.3, (0, 0.7, noise(0.26, 1400 * tune, 5200) * swell(0.26, 1.5)),
                   (0.03, 0.5, noise(0.2, 90, 260 * tune) * hit(0.2, 0.01, 0.04)))
    if kind == "dirt":
        grit = noise(0.2, 2200, 6500) * (rng.random(int(0.2 * RATE)) > 0.985) * hit(0.2, 0.01, 0.07)
        return mix(0.3, (0, 1.0, noise(0.22, 80, 330 * tune) * hit(0.22, 0.006, 0.045)),
                   (0.015, 0.25, noise(0.2, 700, 2600) * hit(0.2, 0.01, 0.04)), (0.02, 0.8, grit))
    t = seconds(0.25)                     # wood: a hollow knock
    knock = sum(a * np.sin(2 * np.pi * f * tune * t) * np.exp(-t / d) for f, a, d in
                ((118, 1, 0.05), (236, 0.55, 0.035), (410, 0.25, 0.02)))
    return mix(0.3, (0, 1, knock * np.minimum(1, t / 0.003)), (0, 0.35, noise(0.1, 500, 2500) * hit(0.1, 0.002, 0.015)))


# --- Tools and farm work -----------------------------------------------------
def dig():
    return mix(0.6, (0.0, 1.0, noise(0.2, 70, 380) * hit(0.2, 0.004, 0.05)),
               (0.02, 0.5, noise(0.3, 900, 4200) * hit(0.3, 0.015, 0.07)),
               (0.24, 0.4, noise(0.32, 500, 3000) * swell(0.32, 1.4)))


def water():
    length = 1.1
    s = 0.35 * noise(length, 1500, 7000) * swell(length, 0.6)
    for _ in range(46):                   # drops landing on soil
        hz = rng.uniform(700, 2100)
        s = s + mix(length, (rng.uniform(0.08, 0.95), rng.uniform(0.08, 0.3), whistle([(0, hz), (0.05, hz * 1.5)], 0.05)))
    return s


def scythe():
    t = seconds(0.45)
    n = noise(0.45, 1200, 6000) * swell(0.45, 2.5)
    return mix(0.6, (0, 0.8, n * (0.6 + 0.4 * t / 0.45)), (0.2, 0.5, noise(0.25, 2800, 8000) * hit(0.25, 0.02, 0.06)))


def chop():
    t = seconds(0.35)
    wood = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, a, d in
               ((190, 1, 0.05), (463, 0.6, 0.035), (890, 0.3, 0.02)))
    return room(mix(0.45, (0, 1, wood * np.minimum(1, t / 0.002)), (0, 0.6, noise(0.12, 900, 6000) * hit(0.12, 0.001, 0.018))), 0.12, 0.5)


def pick():
    return mix(0.35, (0, 0.5, noise(0.14, 1800, 6000) * swell(0.14, 2)), (0.11, 0.9, whistle([(0, 420), (0.06, 880)], 0.07)))


def plant():
    return mix(0.4, (0, 0.8, noise(0.18, 90, 420) * hit(0.18, 0.012, 0.045)), (0.16, 0.6, noise(0.18, 120, 700) * hit(0.18, 0.015, 0.04)))


def tick():
    t = seconds(0.09)
    return np.sin(2 * np.pi * 880 * t) * np.exp(-t / 0.014) * np.minimum(1, t / 0.002) + 0.4 * np.sin(2 * np.pi * 1320 * t) * np.exp(-t / 0.01)


# --- The opening tune, "Going home" ------------------------------------------
def string(midi, length, soft=0.5):
    """One plucked string (Karplus-Strong): a burst of noise going round and round, losing its edge."""
    hz = 440 * 2 ** ((midi - 69) / 12)
    n = int(length * RATE)
    f = np.fft.rfftfreq(n, 1 / RATE)
    period = RATE / hz
    burst = np.zeros(n)
    k = int(period)
    b = rng.uniform(-1, 1, k)
    burst[:k] = b - b.mean()
    # The loop worked out all at once, by pitch, which numpy does far faster than sample by sample.
    w = 2 * np.pi * f / RATE
    keep = 10 ** (-3 * period / RATE / (3.4 * (220 / hz) ** 0.35))
    loop = keep * np.cos(w / 2) * np.exp(-1j * w * period)
    out = np.fft.irfft(np.fft.rfft(burst) * (1 / (1 + (f / (900 + 2600 * soft)) ** 2)) / (1 - loop), n)
    t = np.arange(n) / RATE
    out *= np.minimum(1, (length - t) / 0.25)
    return out / np.abs(out).max()


def tune():
    """D major, slow three-time, 24 bars, about a minute. Low notes roll under a simple melody that
    leaves room for the words on screen. It ends on the home chord."""
    beat = 60 / 76
    # each bar: bass note, then the two chord notes that answer it
    bar = {"D": (38, 57, 62, 66), "G": (43, 59, 62, 67), "A": (45, 57, 61, 64),
           "Bm": (47, 59, 62, 66), "Em": (40, 59, 64, 67), "F#m": (42, 57, 61, 66)}
    chords = "D D G D Bm G A A D F#m G D Em G A D Bm F#m G D Em A D D".split()
    # melody: (bar, beat, note, loudness)
    tune_ = [(2, 0, 74, .8), (2, 2, 76, .6), (3, 0, 78, .9), (4, 0, 78, .8), (4, 1, 76, .6), (4, 2, 74, .7),
             (5, 0, 71, .8), (5, 2, 74, .6), (6, 0, 76, .85), (7, 1, 73, .5), (7, 2, 69, .5),
             (8, 0, 74, .85), (8, 2, 78, .6), (9, 0, 81, .95), (9, 2, 78, .6), (10, 0, 79, .8), (10, 1, 78, .6), (10, 2, 76, .6),
             (11, 0, 78, .85), (12, 0, 76, .75), (12, 2, 79, .6), (13, 0, 78, .8), (13, 1, 76, .6), (13, 2, 74, .6), (14, 0, 76, .8), (15, 0, 74, .85),
             (16, 0, 78, .8), (16, 2, 81, .6), (17, 0, 81, .8), (17, 1, 78, .55), (18, 0, 79, .8), (18, 2, 76, .55), (19, 0, 78, .75),
             (20, 0, 76, .7), (20, 1, 74, .55), (20, 2, 71, .55), (21, 0, 73, .65), (21, 2, 76, .5), (22, 0, 74, .75), (23, 0, 86, .3)]
    slow = lambda b: b * beat + max(0, b - 63) ** 2 * 0.02      # eases off at the end
    parts = []
    for i, name in enumerate(chords):
        bass, a, b, c = bar[name]
        for at, note, loud in ((0, bass, .62), (1, a, .3), (1.5, b, .3), (2, c, .32), (2.5, b, .24)):
            if i == 23 and at > 0:
                continue
            parts.append((slow(i * 3 + at) + 0.3 + rng.uniform(0, .012), loud * rng.uniform(.9, 1.05), string(note, 3.6, .35)))
    for b, at, note, loud in tune_:
        parts.append((slow(b * 3 + at) + 0.3 + rng.uniform(0, .015), loud * .72, string(note, 4.0, .8)))
    length = slow(71) + 5
    s = room(mix(length, *parts), 0.22, 2.2, 3200)
    t = np.arange(len(s)) / RATE
    return s * np.minimum(1, (t[-1] - t) / 3)


# name: (how it's made, how loud its loudest moment is, ogg quality)
SOUNDS = {"wind": (wind, .5, 1), "bird_chickadee": (chickadee, .5, 2), "bird_dove": (dove, .5, 1),
          "dig": (dig, .8, 2), "water": (water, .6, 2), "scythe": (scythe, .6, 2), "chop": (chop, .8, 2),
          "pick": (pick, .6, 2), "plant": (plant, .7, 2), "tick": (tick, .4, 2), "going_home": (tune, .8, 3)}
for ground in ("grass", "dirt", "wood"):
    for i in (1, 2, 3):
        SOUNDS["step_%s_%d" % (ground, i)] = ((lambda g=ground: step(g)), .55, 2)


def save(samples, loud, quality, path):
    data = (samples / np.abs(samples).max() * loud * 32767).astype("<i2")
    with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
        with wave.open(tmp.name, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
            w.writeframes(data.tobytes())
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp.name, "-map_metadata", "-1",
                        "-c:a", "libvorbis", "-q:a", str(quality), path], check=True)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "assets", "sounds")
    os.makedirs(out, exist_ok=True)
    for name, (make, loud, quality) in SOUNDS.items():
        s = make()
        save(s, loud, quality, os.path.join(out, name + ".ogg"))
        print("%-16s %5.1f s" % (name, len(s) / RATE))
