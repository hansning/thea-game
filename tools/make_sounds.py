#!/usr/bin/env python3
"""tools/make_sounds.py: makes Thea's first sounds from scratch (music: tools/make_music.py).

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


def gusts():
    # A windy day: big slow gusts, bare branches rushing, and a low moan round the buildings as each one peaks.
    length = 32.0
    t = seconds(length)
    turn = 2 * np.pi * t / length
    blow = np.clip(.42 + .3 * np.sin(3 * turn) + .22 * np.sin(5 * turn + 1.3) + .16 * np.sin(8 * turn + 4), .08, 1)
    trees = np.roll(blow, int(.7 * RATE)) ** 2            # the trees answer a moment later
    # the moan slides up with the gust; its pitch path is trimmed to whole turns so the loop closes
    hz = 210 + 130 * blow
    cycles = np.cumsum(hz) / RATE
    cycles *= round(cycles[-1]) / cycles[-1]
    moan = np.sin(2 * np.pi * cycles) * (.5 + .5 * noise(length, .5, 6)) * blow ** 4
    return blow ** 1.5 * noise(length, 80, 420, -.6) + .5 * trees * noise(length, 500, 2600, -.4) + .16 * trees * noise(length, 2500, 6000) + .1 * moan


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


# --- Whole mornings and evenings (they loop, so what runs past the end comes back at the start) ---
def around(length, parts):
    """Like mix, but on a circle, and each part has a distance: 0 = close by, 1 = across the field."""
    out = np.zeros(int(length * RATE))
    for at, loud, far, s in parts:
        f = np.fft.rfftfreq(len(s), 1 / RATE)
        s = np.fft.irfft(np.fft.rfft(s) / (1 + (f / (9000 - 5500 * far)) ** 2), len(s))
        np.add.at(out, (int(at * RATE) + np.arange(len(s))) % len(out), loud * (1 - 0.75 * far) * s)
    tail = noise(1.8, 400, 5000) * np.exp(-seconds(1.8) * 2.6)      # the echo goes round the circle too
    echo = np.fft.irfft(np.fft.rfft(out) * np.fft.rfft(tail, len(out)), len(out))
    return out + 0.5 * echo * np.sqrt((out ** 2).mean() / (echo ** 2).mean())


def robin():
    # American robin: short, liquid phrases that rise and fall, "cheerily, cheer up".
    notes, at = [], 0.0
    for _ in range(rng.integers(3, 6)):
        for _ in range(rng.integers(2, 4)):
            hz, long = rng.uniform(2000, 2900), rng.uniform(.11, .19)
            notes.append((at, rng.uniform(.6, 1), whistle([(0, hz), (long / 2, hz * rng.uniform(1.08, 1.3)), (long, hz * rng.uniform(.85, 1.1))], long, .012)))
            at += long + .035
        at += rng.uniform(.28, .5)
    return mix(at + .3, *notes)


def song_sparrow():
    # Song sparrow: three clear notes, a buzz, then a loose trill.
    hz = rng.uniform(3300, 3800)
    notes = [(i * .24, .8, whistle([(0, hz), (.1, hz * .97)], .11)) for i in range(3)]
    notes.append((.74, .5, whistle([(0, hz * 1.35), (.3, hz * 1.3)], .3, .09)))
    notes += [(1.1 + i * .075, .55, whistle([(0, hz * 1.2), (.05, hz * .85)], .055)) for i in range(9)]
    return mix(2.1, *notes)


def blackbird():
    # Red-winged blackbird, "conk-la-REEE": two gurgled notes and a long buzzing trill.
    return mix(1.6, (0, .6, whistle([(0, 1500), (.09, 1900)], .1, .05)), (.13, .6, whistle([(0, 2300), (.1, 1900)], .11, .05)),
               (.27, .9, whistle([(0, 2900), (.2, 3300), (.85, 3050)], .9, .13) * (.6 + .4 * np.sin(2 * np.pi * 52 * seconds(.9)))))


def cardinal():
    # Northern cardinal: a row of long whistles sliding down, "cheer, cheer, cheer".
    return mix(3, *[(i * .48, .8, whistle([(0, 3900), (.12, 2900), (.36, 1900)], .37)) for i in range(5)])


def dawn():
    length, parts = 40.0, []
    for who, times, loud, far in ((robin, (0, 7.5, 15, 23, 31.5), .8, .15), (robin, (4, 12, 20.5, 28, 36), .8, .75),
                                  (song_sparrow, (3.2, 17.5, 33.5), .55, .4), (blackbird, (10, 21.5, 30), .6, .55),
                                  (cardinal, (13.5, 37), .6, .7), (dove, (6, 25.5), .45, .8), (chickadee, (18.8, 27.4), .5, .5)):
        for at in times:
            parts.append((at + rng.uniform(0, 1.2), loud, far, who()))
    return around(length, parts)


def crickets():
    """Field crickets chirping three pulses at a time, slower tree crickets behind, and a faint high trill."""
    length, parts = 24.0, []

    def chirp(hz, pulses, each):
        return mix(pulses * each * 1.5 + .02, *[(i * each * 1.5, .7 + .3 * i / pulses, whistle([(0, hz), (each, hz * .985)], each + .02)
                                                 * swell(each + .02, .7)) for i in range(pulses)])
    for hz, count, pulses, each, loud, far in ((4650, 46, 3, .022, .7, .2), (4900, 39, 3, .024, .6, .6), (4450, 52, 3, .02, .6, .85),
                                               (2950, 40, 5, .02, .32, .5), (3080, 37, 5, .021, .32, .9)):
        rest = rng.uniform(0, length)                      # each one goes quiet for a while
        for i in range(count):
            at = (i + rng.uniform(-.04, .04)) * length / count
            if (at - rest) % length > 3.5:
                parts.append((at % length, loud * rng.uniform(.8, 1), far, chirp(hz * rng.uniform(.997, 1.003), pulses, each)))
    t = seconds(length)
    trill = np.sin(2 * np.pi * 6200 * t) * (.5 + .5 * np.sin(2 * np.pi * 40 * t)) ** 2 * (.6 + .4 * np.sin(2 * np.pi * 3 * t / length))
    return around(length, parts) + .025 * trill


def peepers():
    """Spring peepers, the tiny frogs of early spring: each one gives a clear, rising peep about once a second."""
    length, parts = 24.0, []
    for i in range(14):
        hz, count = rng.uniform(2750, 3150), int(rng.integers(19, 29))
        far = .25 + .7 * i / 13
        shift, rest = rng.uniform(0, 1), rng.uniform(0, length)       # each one stops for a breather
        for k in range(count):
            at = (k + shift + rng.uniform(-.05, .05)) * length / count % length
            if (at - rest) % length > 5:
                parts.append((at, rng.uniform(.6, .9), far, whistle([(0, hz * .93), (.12, hz * 1.04)], .13) * swell(.13, .6)))
    return around(length, parts)


def roof_rain():
    """Rain pattering on the roof, heard from indoors: separate soft drops, and no hiss behind them (Hans)."""
    length, parts = 24.0, []
    for _ in range(300):
        hz, fade = rng.uniform(420, 1250), rng.uniform(.007, .018)
        t = seconds(.16)
        drop = np.sin(2 * np.pi * hz * t * (1 - .5 * t)) * np.exp(-t / fade) * np.minimum(1, t / .003) * np.minimum(1, (.16 - t) / .02)
        parts.append((rng.uniform(0, length), rng.uniform(.15, .6) ** 1.5, rng.uniform(.3, .9), drop))
    for _ in range(9):                                     # now and then a fatter drop from the eaves
        parts.append((rng.uniform(0, length), .3, .3, whistle([(0, 480), (.05, 620)], .07) * swell(.07)))
    return around(length, parts)


# --- Thea's feet -------------------------------------------------------------
def step(kind):
    tune = rng.uniform(0.9, 1.1)          # no two steps are quite alike
    # (Hans, 2026-12-25: the first grass and dirt were all hiss, like shuffling and static. So these are
    # a soft, dull pat, with only a breath of grass over it.)
    if kind == "grass":
        return mix(0.3, (0, 1, noise(0.24, 70, 240 * tune, -.5) * hit(0.24, 0.022, 0.05)),
                   (0.01, 0.1, noise(0.18, 500, 1300 * tune, -.6) * swell(0.18, 2)))
    if kind == "dirt":
        return mix(0.3, (0, 1, noise(0.22, 80, 300 * tune, -.4) * hit(0.22, 0.01, 0.045)),
                   (0.01, 0.16, noise(0.12, 500, 1500, -.5) * hit(0.12, 0.012, 0.03)))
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
    # A gentle pour: a low, soft burble and a few round drops (Hans, 2026-12-25: the first one was very annoying,
    # all hiss and chirps, and it's heard dozens of times a day).
    length = 0.9
    s = .5 * noise(length, 220, 900, -.6) * (.7 + .3 * noise(length, 2, 14)) * swell(length, 1.3)
    for at in np.linspace(.12, .66, 6):
        hz = rng.uniform(330, 620)
        s = s + mix(length, (at + rng.uniform(-.03, .03), rng.uniform(.12, .22), whistle([(0, hz), (.07, hz * 1.18)], .08) * swell(.08)))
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


# name: (how it's made, how loud its loudest moment is, ogg quality)
SOUNDS = {"wind": (wind, .5, 1), "bird_chickadee": (chickadee, .5, 2),
          "dig": (dig, .8, 2), "water": (water, .6, 2), "scythe": (scythe, .6, 2), "chop": (chop, .8, 2),
          "pick": (pick, .6, 2), "plant": (plant, .7, 2), "tick": (tick, .4, 2),
          "gusts": (gusts, .6, 1), "dawn": (dawn, .6, 2), "crickets": (crickets, .5, 2),
          "peepers": (peepers, .5, 1), "roof_rain": (roof_rain, .5, 1)}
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
