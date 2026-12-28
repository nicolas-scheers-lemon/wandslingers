#!/usr/bin/env python3
"""Synthesises every sound in ../audio from scratch (standard library only).
Run: python3 tools/make_audio.py [name ...]   Swap any WAV for your own file of the same name."""
import array, math, os, random, sys, wave
from multiprocessing import Pool

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
TAU = math.tau


def silence(seconds):
    return [0.0] * int(seconds * SR)


def add(buf, src, at=0.0, gain=1.0, loop=False):
    start, n = int(at * SR), len(buf)
    for i, v in enumerate(src):
        j = start + i
        if j >= n:
            if not loop:
                break
            j %= n
        buf[j] += v * gain


def tone(seconds, freq, end=None, decay=5.0, attack=0.004, fm=0.0, ratio=2.0, fm_decay=8.0):
    """Sine with optional pitch slide and FM (gives bell and metal sounds)."""
    out, phase, end = [], 0.0, end or freq
    n = int(seconds * SR)
    for i in range(n):
        t = i / SR
        phase += freq * (end / freq) ** (i / n) / SR
        mod = fm * math.exp(-fm_decay * t) * math.sin(TAU * phase * ratio) if fm else 0.0
        env = min(1.0, t / attack) * math.exp(-decay * t) * min(1.0, (n - i) / (0.01 * SR))
        out.append(math.sin(TAU * phase + mod) * env)
    return out


def noise(rng, seconds, freq, end=None, q=1.0, mode="band", decay=5.0, attack=0.004):
    """White noise through a sweeping filter."""
    low = band = 0.0
    out, end = [], end or freq
    n = int(seconds * SR)
    damp = 1.0 / q
    for i in range(n):
        t = i / SR
        f = 2.0 * math.sin(math.pi * min(freq * (end / freq) ** (i / n), SR / 7) / SR)
        low += f * band
        high = rng.uniform(-1, 1) - low - damp * band
        band += f * high
        v = {"band": band, "low": low, "high": high}[mode]
        out.append(v * min(1.0, t / attack) * math.exp(-decay * t) * min(1.0, (n - i) / (0.02 * SR)))
    return out


def reverb(dry, wet=0.25, feedback=0.78, spread=0, loop=False):
    """Small Schroeder reverb. For loops it runs twice so the tail wraps round the seam."""
    n = len(dry)
    combs = [[[0.0] * (d + spread), 0, 0.0] for d in (811, 887, 953, 1021)]
    passes = [[0.0] * d for d in (277, 113)]
    pos = [0, 0]
    out = [0.0] * n
    for lap in range(2 if loop else 1):
        for i in range(n):
            x, s = dry[i] * 0.25, 0.0
            for c in combs:
                line, p, lp = c
                y = line[p]
                lp = y * 0.65 + lp * 0.35
                line[p] = x + lp * feedback
                c[1] = p + 1 if p + 1 < len(line) else 0
                c[2] = lp
                s += y
            for k in (0, 1):
                line, p = passes[k], pos[k]
                y = line[p]
                line[p] = s + y * 0.5
                s = y - s * 0.5
                pos[k] = p + 1 if p + 1 < len(line) else 0
            out[i] = dry[i] * (1 - wet) + s * wet * 2.0
    return out


def save(name, channels, peak):
    top = max(max(abs(v) for v in c) for c in channels) or 1.0
    data = array.array("h")
    for frame in zip(*channels):
        for v in frame:
            data.append(int(v / top * peak * 32767))
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(len(channels))
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


# --- Effects ---

def cast_fireball(r):
    b = silence(0.9)
    add(b, noise(r, 0.8, 300, 1400, 0.8, decay=5, attack=0.05))
    add(b, noise(r, 0.6, 220, 90, 1, "low", decay=6), gain=0.8)
    add(b, tone(0.4, 190, 70, decay=8), gain=0.7)
    return b


def hit_fireball(r):
    b = silence(1.4)
    add(b, tone(0.7, 130, 34, decay=5, fm=1.5, ratio=0.5))
    add(b, noise(r, 1.2, 1800, 120, 0.7, "low", decay=4), gain=0.9)
    for _ in range(22):  # crackle
        add(b, noise(r, 0.03, r.uniform(1500, 3000), decay=90), r.uniform(0.1, 1.1), r.uniform(0.1, 0.35))
    return reverb(b, 0.2)


def cast_ice(r):
    b = silence(0.7)
    add(b, noise(r, 0.35, 1500, 3100, 2.5, decay=9, attack=0.01), gain=0.5)
    for i, f in enumerate((1568, 2093, 2637, 3136)):
        add(b, tone(0.4, f, f * 1.03, decay=11, fm=1.2, ratio=2.76), i * 0.025, 0.35)
    return reverb(b, 0.25)


def hit_ice(r):
    b = silence(0.9)
    add(b, noise(r, 0.2, 2800, 1200, 1, "high", decay=22), gain=0.6)
    for _ in range(16):
        f = r.uniform(1800, 5200)
        add(b, tone(0.25, f, decay=r.uniform(16, 30), fm=1.5, ratio=1.41), r.uniform(0, 0.3) ** 1.4, r.uniform(0.15, 0.4))
    return reverb(b, 0.2)


def lightning(r):
    b = silence(1.6)
    add(b, noise(r, 0.12, 3000, 900, 0.6, "high", decay=25), gain=1.0)
    for _ in range(9):
        add(b, noise(r, 0.05, r.uniform(900, 3000), decay=60), r.uniform(0.02, 0.35), r.uniform(0.4, 0.9))
    add(b, tone(0.35, 900, 90, decay=9, fm=6, ratio=1.37), gain=0.35)
    add(b, noise(r, 1.5, 320, 70, 0.8, "low", decay=2.8, attack=0.03), 0.05, 0.9)
    return reverb(b, 0.2)


def shield(r):
    b = silence(1.2)
    for f, g in ((220, 0.7), (330, 0.5), (442, 0.4), (663, 0.25)):
        add(b, tone(1.1, f * 0.85, f, decay=3, attack=0.06, fm=0.8, ratio=3.0), gain=g)
    add(b, noise(r, 0.5, 400, 2400, 2, decay=6, attack=0.1), gain=0.3)
    return reverb(b, 0.3)


def heal(r):
    b = silence(1.5)
    for i, f in enumerate((523, 659, 784, 1047, 1319)):
        add(b, tone(0.9, f, decay=4.5, fm=0.7, ratio=3.0), i * 0.085, 0.45)
    return reverb(b, 0.35)


def blink(r):
    b = silence(0.8)
    add(b, noise(r, 0.22, 500, 3000, 2, decay=2, attack=0.15), gain=0.7)
    add(b, tone(0.3, 1300, 180, decay=9, fm=2, ratio=1.5), 0.18, 0.7)
    add(b, noise(r, 0.25, 700, 150, 1, "low", decay=14), 0.2, 0.9)
    return reverb(b, 0.3)


def ready(r):
    b = silence(0.8)
    for i, f in enumerate((880, 1319)):
        add(b, tone(0.6, f, decay=7, fm=1.0, ratio=3.5), i * 0.07, 0.5)
    return reverb(b, 0.3)


def cast_spark(r):
    b = silence(0.45)
    add(b, tone(0.35, 620, 1250, decay=10, fm=1.5, ratio=1.5), gain=0.6)
    add(b, noise(r, 0.2, 900, 2200, 2, decay=14), gain=0.4)
    return reverb(b, 0.2)


def hit_spark(r):
    b = silence(0.5)
    add(b, tone(0.3, 900, 220, decay=13, fm=2.5, ratio=1.7), gain=0.7)
    add(b, noise(r, 0.12, 1800, 500, 1, decay=26), gain=0.6)
    return reverb(b, 0.2)


def fire_ring(r):
    b = silence(2.4)
    add(b, noise(r, 1.0, 200, 1500, 0.8, decay=3, attack=0.12))
    add(b, noise(r, 2.3, 380, 240, 0.8, "low", decay=1.1, attack=0.2), gain=0.8)
    for _ in range(40):
        add(b, noise(r, 0.03, r.uniform(1400, 3000), decay=90), r.uniform(0.2, 2.2), r.uniform(0.1, 0.3))
    return b


def hotfoot(r):
    """A match struck, then small quick steps on hot coals."""
    b = silence(1.3)
    add(b, noise(r, 0.35, 900, 3200, 1.2, decay=9, attack=0.03), gain=0.9)
    add(b, noise(r, 0.8, 300, 700, 0.8, "low", decay=4, attack=0.1), 0.1, 0.9)
    for k in range(6):
        add(b, noise(r, 0.12, 2600, 1300, 1.5, decay=32), 0.32 + k * 0.13, 0.6 - 0.06 * k)
        add(b, tone(0.07, 190, 90, decay=38), 0.32 + k * 0.13, 0.5)
    return b


def cheer(r):
    """A few hundred ghosts on their feet: a roar that swells, holds, comes back once more and dies away."""
    b = silence(7.5)
    for wave, count, gain in ((0.0, 46, 0.07), (1.3, 40, 0.06), (2.7, 34, 0.05)):
        for _ in range(count):
            f = r.choice((150, 190, 230, 290, 360)) * r.uniform(0.92, 1.1)
            add(b, tone(3.2, f, f * r.uniform(1.05, 1.35), decay=r.uniform(0.9, 1.7), attack=r.uniform(0.15, 0.6), fm=r.uniform(1.0, 2.2), ratio=r.choice((2, 3)), fm_decay=0.6), wave + r.uniform(0, 0.8), gain)
    add(b, noise(r, 6.4, 700, 950, 0.8, decay=0.6, attack=0.4), 0, 0.55)
    add(b, noise(r, 6.0, 1700, 1200, 1.4, decay=0.7, attack=0.3), 0.1, 0.3)
    for _ in range(260):  # clapping, or whatever it is ghosts do
        add(b, noise(r, 0.05, r.uniform(1100, 2300), decay=70), 0.25 + r.uniform(0, 1.0) ** 1.4 * 5.6, 0.13)
    fade = int(1.5 * SR)
    for i in range(fade):
        b[len(b) - fade + i] *= 1 - i / fade
    return reverb(b, 0.45, 0.84)


def ice_wall(r):
    b = silence(1.2)
    add(b, noise(r, 0.5, 180, 900, 0.9, decay=6, attack=0.03))
    add(b, tone(0.4, 70, 120, decay=8, fm=2, ratio=0.5), gain=0.8)
    for i in range(18):
        add(b, tone(0.2, r.uniform(1300, 3800), decay=22, fm=1.6, ratio=1.41), i * 0.022, r.uniform(0.15, 0.35))
    return reverb(b, 0.25)


def skate(r):
    b = silence(1.0)
    add(b, noise(r, 0.8, 1200, 3100, 2.5, decay=4, attack=0.12), gain=0.6)
    add(b, tone(0.7, 1400, 2300, decay=5, attack=0.08, fm=0.8, ratio=2.76), gain=0.35)
    return reverb(b, 0.3)


def pickup(r):
    b = silence(1.2)
    for i, f in enumerate((587, 880, 1175, 1760)):
        add(b, tone(0.8, f, decay=5, fm=1.0, ratio=2), i * 0.06, 0.45)
    return reverb(b, 0.35)


def smash(r):
    b = silence(0.9)
    add(b, noise(r, 0.12, 1500, 500, 0.8, decay=22), gain=0.9)
    for i in range(14):
        f = r.uniform(900, 3200)
        add(b, tone(0.25, f, decay=r.uniform(18, 35), fm=1.5, ratio=r.uniform(1.3, 2.9)), r.uniform(0, 0.3), r.uniform(0.15, 0.4))
    return reverb(b, 0.15)


def brew(r):
    b = silence(0.9)
    for i in range(9):
        f = r.uniform(220, 520)
        add(b, tone(0.14, f, f * 2.1, decay=14, attack=0.01), i * 0.06 + r.uniform(0, 0.03), 0.5)
    add(b, tone(0.6, 660, 990, decay=5, attack=0.03, fm=0.6), 0.1, 0.35)
    return reverb(b, 0.3)


def boil(r):
    """A big pot that has had enough. Runs into the next one of itself."""
    b = silence(3.4)
    for i in range(46):
        f = r.uniform(85, 300)
        add(b, tone(r.uniform(0.09, 0.2), f, f * r.uniform(1.7, 2.6), decay=11, attack=0.012, fm=0.5), r.uniform(0, 2.9), r.uniform(0.3, 0.8))
    for i in range(6):
        add(b, noise(r, 0.9, 1500, 2600, 0.8, decay=3, attack=0.25), i * 0.42, 0.12)
    return reverb(b, 0.15)


def potion(r):
    b = silence(1.6)
    add(b, noise(r, 0.6, 300, 2200, 1.2, decay=6), gain=0.6)
    for i, f in enumerate((523, 659, 784, 1047)):
        add(b, tone(1.0, f, decay=4, fm=0.8, ratio=2), 0.1 + i * 0.08, 0.4)
    return reverb(b, 0.35)


def gunshot(r):
    b = silence(1.3)
    add(b, noise(r, 0.05, 3000, 1800, 0.6, "high", decay=60, attack=0.0005), gain=1.0)
    add(b, noise(r, 0.5, 1900, 160, 0.7, "low", decay=11, attack=0.001), gain=1.3)
    add(b, tone(0.3, 210, 45, decay=13, attack=0.001, fm=2, ratio=0.5), gain=1.0)
    add(b, noise(r, 0.8, 700, 250, 1, decay=5, attack=0.08), 0.12, 0.2)  # the canyon answers
    return reverb(b, 0.25)


def ricochet(r):
    b = silence(0.8)
    add(b, noise(r, 0.08, 2200, 700, 1, decay=40), gain=0.8)
    add(b, tone(0.5, 3100, 900, decay=8, fm=1.4, ratio=1.5), 0.01, 0.35)
    return reverb(b, 0.25)


def boom(r):
    b = silence(1.8)
    add(b, tone(1.0, 110, 26, decay=4, attack=0.002, fm=2.5, ratio=0.5))
    add(b, noise(r, 1.4, 1400, 80, 0.7, "low", decay=3.8, attack=0.002), gain=1.2)
    rubble(r, b, 26, 1.1, 0.4)
    return reverb(b, 0.2)


def throw(r):
    b = silence(0.5)
    add(b, noise(r, 0.4, 500, 1500, 2, decay=8, attack=0.06))
    return b


def slap(r):
    b = silence(0.6)
    add(b, noise(r, 0.05, 1700, 1000, 0.7, decay=55, attack=0.0005), gain=1.3)
    add(b, noise(r, 0.12, 2800, 1500, 0.8, "high", decay=45, attack=0.0005), 0.004, 0.6)
    add(b, tone(0.12, 260, 120, decay=30, attack=0.001), gain=0.6)
    return reverb(b, 0.18)


def croak(r):
    b = silence(0.6)
    for at, long, f in ((0.0, 0.1, 150), (0.13, 0.2, 190)):
        for k in range(int(long / 0.016)):
            add(b, tone(0.03, f * 2.2, f * 1.6, decay=70, attack=0.002, fm=2.0, ratio=1.5), at + k * 0.016, 0.7)
    return reverb(b, 0.2)


def hoot(r):
    b = silence(2.6)
    for at, long, f in ((0.0, 0.22, 372), (0.42, 0.16, 366), (0.66, 0.75, 384)):
        add(b, tone(long + 0.2, f, f * 0.93, decay=4 / (long + 0.2), attack=0.05, fm=0.25, ratio=2.0), at, 0.9)
        add(b, noise(r, long, 420, 380, 3.0, decay=6, attack=0.05), at, 0.12)
    return reverb(b, 0.5)


def boing(r):
    b = silence(0.8)
    add(b, tone(0.5, 130, 520, decay=8, attack=0.004, fm=1.6, ratio=1.5, fm_decay=9), gain=0.9)
    add(b, tone(0.3, 90, 200, decay=14, attack=0.002), gain=0.8)
    return reverb(b, 0.15)


def chime(r):
    b = silence(1.8)
    for i, f in enumerate((1175, 1568, 1976, 2637)):
        add(b, tone(1.0, f, decay=5, fm=0.7, ratio=3.0), i * 0.09, 0.35)
    return reverb(b, 0.45)


def shriek(r):
    """A mandrake that did not want to be pulled up."""
    b = silence(1.5)
    for i, f in enumerate((1250, 1480, 1120)):
        add(b, tone(0.42, f * 0.7, f * 1.25, decay=3.5, attack=0.02, fm=2.6, ratio=0.52, fm_decay=1.5), i * 0.3, 0.6)
        add(b, tone(0.42, f * 1.42, f * 2.4, decay=5, attack=0.02, fm=1.5, ratio=0.21, fm_decay=2), i * 0.3, 0.25)
    add(b, noise(r, 0.9, 2600, 3400, 1.2, decay=3, attack=0.03), gain=0.3)
    return reverb(b, 0.22)


def toll(r):
    """A cracked church bell, a long way off and very large."""
    b = silence(5.0)
    for ratio, g, d in ((0.5, 0.9, 0.7), (1, 1, 0.9), (1.19, 0.65, 1.1), (1.5, 0.4, 1.5), (2.0, 0.5, 1.6), (2.74, 0.3, 2.6), (4.07, 0.16, 4.5)):
        add(b, tone(4.8, 98 * ratio, decay=d, attack=0.003, fm=0.5, ratio=1.41, fm_decay=2), gain=g)
        add(b, tone(4.8, 98 * ratio * 1.004, decay=d, attack=0.003), gain=g * 0.5)
    add(b, noise(r, 0.1, 1400, 500, 1, decay=35), gain=0.5)
    return reverb(b, 0.45, 0.86)


def heart(r):
    b = silence(0.55)
    add(b, tone(0.18, 72, 42, decay=17, attack=0.006), gain=1.0)
    add(b, tone(0.2, 60, 36, decay=17, attack=0.006), 0.17, 0.75)
    add(b, noise(r, 0.08, 180, 90, 1, "low", decay=30), gain=0.4)
    return b


def stomp(r):
    b = silence(0.6)
    add(b, tone(0.35, 88, 30, decay=11, attack=0.002, fm=1.6, ratio=0.5))
    add(b, noise(r, 0.2, 520, 120, 0.8, "low", decay=17, attack=0.002), gain=1.0)
    rubble(r, b, 5, 0.3, 0.15)
    return reverb(b, 0.15)


def spur(r):
    b = silence(0.6)
    add(b, noise(r, 0.1, 420, 160, 0.9, "low", decay=26), gain=0.9)
    for i in range(3):  # ching
        for f in (3900, 5230, 6710):
            add(b, tone(0.3, f * r.uniform(0.98, 1.02), decay=16, fm=0.6, ratio=1.9), 0.05 + i * 0.055, 0.14 / (i + 1))
    return reverb(b, 0.18)


def grunt(r):
    """Someone very large who has decided."""
    b = silence(1.3)
    for f, g in ((62, 1.0), (93, 0.45), (124.6, 0.35)):
        add(b, tone(1.0, f * 1.12, f * 0.78, decay=2.6, attack=0.07, fm=3.4, ratio=0.503, fm_decay=1.4), gain=g)
    add(b, noise(r, 0.9, 420, 210, 2.2, decay=3.2, attack=0.08), gain=0.9)
    add(b, noise(r, 0.5, 1300, 500, 1.4, decay=7, attack=0.1), 0.02, 0.25)
    return reverb(b, 0.22)


def rattle(r):
    """Old bones, and a laugh without lungs."""
    b = silence(1.5)
    at = 0.0
    for i in range(17):
        f = r.uniform(700, 1500)
        add(b, tone(0.07, f, f * 0.8, decay=55, attack=0.001, fm=1.4, ratio=1.7), at, r.uniform(0.35, 0.8))
        add(b, noise(r, 0.03, 2300, decay=90), at, 0.3)
        at += r.uniform(0.03, 0.08)
    for i in range(4):
        add(b, noise(r, 0.14, 900 - i * 90, 500, 3, decay=14, attack=0.02), 0.25 + i * 0.17, 0.9)
    return reverb(b, 0.3)


def whisper(r):
    """Your own voice, backwards, from under the floor."""
    b = silence(1.6)
    at = 0.0
    for i in range(7):
        long = r.uniform(0.12, 0.26)
        f = r.choice((900, 1400, 2100, 2900))
        add(b, noise(r, long, f, f * r.uniform(0.7, 1.5), 3.5, decay=2, attack=long * 0.7), at, 0.5 + 0.08 * i)
        at += long * r.uniform(0.6, 1.0)
    add(b, tone(1.5, 46, 62, decay=1.2, attack=0.9, fm=2.2, ratio=0.5), gain=0.7)
    return reverb(b, 0.4)


def moan(r):
    """Wind through a door that should be shut."""
    b = silence(2.4)
    for f, g in ((196, 1.0), (207, 0.7), (294, 0.4), (587, 0.2)):
        add(b, tone(2.2, f * 0.8, f * 1.16, decay=1.0, attack=0.6, fm=0.7, ratio=2.01), gain=g * 0.6)
    add(b, noise(r, 2.2, 500, 1500, 5, decay=0.9, attack=0.7), gain=0.9)
    return reverb(b, 0.5, 0.86)


def howl(r):
    b = silence(3.2)
    for start, f, g in ((0.0, 300, 1.0), (0.45, 372, 0.45), (0.8, 246, 0.4)):
        add(b, tone(0.55, f * 0.62, f * 1.12, decay=0.6, attack=0.16, fm=0.8, ratio=1.0), start, g)
        add(b, tone(1.9, f * 1.12, f * 0.84, decay=1.5, attack=0.12, fm=0.7, ratio=1.0), start + 0.42, g)
    add(b, noise(r, 2.2, 700, 420, 3, decay=1.3, attack=0.3), 0.1, 0.25)
    return reverb(b, 0.5, 0.86)


def snarl(r):
    b = silence(0.95)
    for i in range(26):  # a growl is a row of little barks
        at = i * 0.029
        f = 118 + 60 * math.sin(i / 26 * math.pi)
        add(b, tone(0.07, f, f * 0.7, decay=32, attack=0.003, fm=4.0, ratio=1.41), at, 0.4 + 0.6 * math.sin(i / 26 * math.pi))
    add(b, noise(r, 0.8, 900, 1500, 1.6, decay=2.4, attack=0.2), gain=0.6)
    return reverb(b, 0.16)


def lion(r):
    b = silence(2.8)
    for i in range(52):
        part = i / 52
        loud = min(1.0, part * 5) * (1 - part) ** 0.7
        f = 92 + 46 * math.sin(min(1.0, part * 1.6) * math.pi)
        add(b, tone(0.11, f, f * 0.72, decay=19, attack=0.004, fm=5.0, ratio=0.503), i * 0.037, loud)
    add(b, noise(r, 2.0, 380, 210, 1.2, decay=1.5, attack=0.18), gain=1.0)
    add(b, noise(r, 1.7, 1100, 600, 1.4, decay=2.0, attack=0.15), gain=0.4)
    return reverb(b, 0.32, 0.8)


def purr(r):
    b = silence(2.8)
    for i in range(62):
        at = i * 0.04
        swell = 0.55 + 0.45 * (1 if (at % 1.3) < 0.75 else 0.45)
        add(b, noise(r, 0.045, 210, 150, 1.4, decay=60, attack=0.004), at, 1.1 * swell)
        add(b, tone(0.05, 88, 70, decay=45, attack=0.004), at, 0.55 * swell)
    return reverb(b, 0.08)


def horn(r):
    """The loop line wants to leave."""
    b = silence(1.5)
    for f, g in ((311, .5), (370, .5), (466, .35)):
        add(b, tone(0.9, f, f * 0.985, decay=2.2, attack=0.03, fm=0.7, ratio=1.0, fm_decay=1), gain=g)
    add(b, noise(r, 0.7, 900, 500, 1.2, decay=5, attack=0.05), 0.6, 0.5)
    return reverb(b, 0.35)


def pachin(r):
    """A steel ball on a nail."""
    b = silence(0.35)
    add(b, tone(0.16, 2900, 2600, decay=40, attack=0.0005, fm=1.8, ratio=2.3), gain=0.7)
    add(b, tone(0.1, 1450, 1300, decay=45, attack=0.0005), gain=0.4)
    add(b, noise(r, 0.02, 4200, decay=120), gain=0.4)
    return b


def tumble(r):
    """Something round and heavy, and it is coming this way."""
    b = silence(1.5)
    for i in range(6):
        add(b, tone(0.2, 105 - i * 4, 60, decay=16, attack=0.004, fm=0.9, ratio=1.4), i * 0.17, 0.9 - i * 0.07)
        add(b, noise(r, 0.12, 420, 200, 1, decay=20), i * 0.17, 0.6)
    add(b, noise(r, 1.1, 260, 180, 1.5, decay=1.5, attack=0.1), gain=0.6)
    return reverb(b, 0.25)


def groan(r):
    """A mouth as big as a house, and nothing behind it."""
    b = silence(3.0)
    for f, g in ((62, 1.0), (93, .6), (124.5, .4)):
        add(b, tone(2.3, f, f * 0.72, decay=1.1, attack=0.25, fm=2.4, ratio=0.5, fm_decay=0.6), gain=g)
    add(b, noise(r, 2.0, 420, 190, 2.5, decay=1.3, attack=0.3), gain=0.8)
    for i in range(12):
        add(b, tone(0.08, r.uniform(500, 900), r.uniform(300, 500), decay=45, attack=0.001, fm=1.5, ratio=1.7), 0.5 + i * 0.09, r.uniform(0.15, 0.4))
    return reverb(b, 0.5)


def splash(r):
    b = silence(1.3)
    add(b, tone(0.16, 320, 760, decay=16, attack=0.004), gain=0.8)
    add(b, noise(r, 0.35, 1500, 600, 0.9, decay=11), 0.02, 0.5)
    for i, f in enumerate((900, 1240, 1010)):
        add(b, tone(0.1, f, f * 1.5, decay=30, attack=0.003), 0.2 + i * 0.11, 0.25)
    return reverb(b, 0.4)


def pluck(r):
    b = silence(0.7)
    add(b, noise(r, 0.12, 700, 1900, 1.0, decay=22), gain=0.7)
    add(b, tone(0.14, 240, 620, decay=18, attack=0.003), 0.05, 0.9)
    add(b, tone(0.4, 1320, decay=9, fm=0.5), 0.12, 0.22)
    return reverb(b, 0.2)


def drink(r):
    b = silence(1.2)
    for i in range(3):
        add(b, tone(0.16, 190 + i * 25, 420 + i * 40, decay=12, attack=0.02, fm=0.8, ratio=0.5), i * 0.17, 0.9)
    for i, f in enumerate((659, 988)):
        add(b, tone(0.6, f, decay=6, fm=0.6), 0.5 + i * 0.07, 0.3)
    return reverb(b, 0.2)


def cackle(r):
    """Something small that has your purse."""
    b = silence(1.1)
    at = 0.0
    for i in range(7):
        f = 760 - i * 38 + r.uniform(-30, 30)
        add(b, tone(0.12, f * 0.8, f * 1.35, decay=16, attack=0.006, fm=2.4, ratio=0.51, fm_decay=5), at, 0.75)
        add(b, noise(r, 0.05, 2400, 1700, 2, decay=40), at, 0.2)
        at += 0.085 + 0.006 * i
    return reverb(b, 0.25)


def squeak(r):
    b = silence(0.5)
    add(b, tone(0.2, 820, 1650, decay=9, attack=0.004, fm=2.0, ratio=0.5, fm_decay=6), gain=0.8)
    add(b, tone(0.22, 1500, 520, decay=11, attack=0.004, fm=1.6, ratio=0.5), 0.1, 0.6)
    return reverb(b, 0.18)


def clank(r):
    """A spell that does not get through an iron plate."""
    b = silence(0.8)
    for f, g, d in ((410, 0.8, 12), (1033, 0.6, 14), (1590, 0.4, 17), (2710, 0.25, 22)):
        add(b, tone(0.6, f, f * 0.985, decay=d, attack=0.0008, fm=1.5, ratio=1.83, fm_decay=20), gain=g)
    add(b, noise(r, 0.05, 2800, 900, 0.8, decay=50, attack=0.0005), gain=0.8)
    return reverb(b, 0.2)


def gong(r):
    """The cauldron takes a knock."""
    b = silence(1.7)
    for f, g, d in ((131, 1.0, 3.2), (208, 0.7, 4.2), (347, 0.5, 5.5), (590, 0.3, 8)):
        add(b, tone(1.6, f * 1.02, f, decay=d, attack=0.002, fm=1.2, ratio=1.41, fm_decay=6), gain=g)
    add(b, noise(r, 0.08, 1200, 400, 1, decay=30), gain=0.7)
    for i in range(4):  # and slops over
        f = r.uniform(260, 480)
        add(b, tone(0.12, f, f * 2.0, decay=16, attack=0.01), 0.15 + i * 0.09, 0.25)
    return reverb(b, 0.3)


def rooster(r):
    """Morning, at last."""
    b = silence(2.9)
    for at, long, a, z, g in ((0.0, 0.2, 470, 690, 0.8), (0.24, 0.16, 640, 700, 0.8), (0.45, 0.26, 700, 980, 1.0), (0.72, 1.35, 1010, 560, 1.0)):
        for part, h in ((1.0, 0.8), (2.0, 0.45), (3.01, 0.25)):
            add(b, tone(long + 0.1, a * part, z * part, decay=0.8 / (long + 0.1), attack=0.03, fm=1.7, ratio=0.5, fm_decay=0.6), at, g * h)
        add(b, noise(r, long, 1900, 1400, 2.5, decay=2.5, attack=0.03), at, 0.3)
    return reverb(b, 0.4)


def clunk(r):
    """A can drops out of a machine."""
    b = silence(0.6)
    add(b, noise(r, 0.06, 900, 300, 1, decay=40), gain=0.8)
    add(b, tone(0.25, 210, 120, decay=16, attack=0.001, fm=2, ratio=1.5), gain=0.8)
    add(b, tone(0.3, 1240, 1180, decay=22, attack=0.001, fm=1.4, ratio=1.7), 0.07, 0.4)
    return reverb(b, 0.15)


def clink(r):
    """A few coins on wood."""
    b = silence(0.5)
    for i in range(4):
        f = r.uniform(3100, 4600)
        add(b, tone(0.18, f, decay=28, attack=0.001, fm=0.7, ratio=1.41), i * 0.045 + r.uniform(0, 0.02), 0.5)
        add(b, tone(0.06, 340, 260, decay=50, attack=0.001), i * 0.045, 0.4)
    return reverb(b, 0.12)


def card(r):
    """A card slides over felt."""
    b = silence(0.25)
    add(b, noise(r, 0.13, 2200, 4800, 1.2, decay=16, attack=0.02), gain=0.9)
    add(b, noise(r, 0.04, 1500, 700, 1, decay=60), 0.12, 0.8)
    return b


def dice(r):
    """Dice in a leather cup, and down on the table."""
    b = silence(1.1)
    for i in range(22):
        f = r.uniform(1500, 2700)
        add(b, tone(0.04, f, f * 0.8, decay=80, attack=0.001, fm=1.2, ratio=1.6), r.uniform(0.0, 0.62), r.uniform(0.2, 0.6))
        add(b, noise(r, 0.03, 700, decay=80), r.uniform(0.0, 0.62), 0.35)
    add(b, tone(0.25, 180, 90, decay=18, attack=0.001, fm=1.4, ratio=1.4), 0.7, 1.0)
    add(b, noise(r, 0.08, 1200, 400, 1, decay=40), 0.7, 0.9)
    return reverb(b, 0.12)


def mole(r):
    """Hrmf."""
    b = silence(0.8)
    for at, f, g in ((0.0, 150, 0.8), (0.2, 118, 1.0), (0.42, 132, 0.6)):
        for h, v in ((1, 1.0), (2, 0.5), (3, 0.3)):
            add(b, tone(0.2, f * h, f * h * 0.85, decay=9, attack=0.03, fm=1.8, ratio=0.5, fm_decay=2), at, g * v)
        add(b, noise(r, 0.12, 700, 420, 2.5, decay=14, attack=0.02), at, 0.4 * g)
    return reverb(b, 0.12)


def cluck(r):
    b = silence(0.55)
    for at, f, g in ((0.0, 620, 0.6), (0.13, 560, 0.5), (0.27, 760, 1.0)):
        add(b, tone(0.11, f, f * 1.5, decay=20, attack=0.008, fm=2.4, ratio=0.5, fm_decay=6), at, g)
        add(b, tone(0.08, f * 2.6, f * 2.1, decay=28, attack=0.006, fm=1.2, ratio=1.5), at, g * 0.3)
    return reverb(b, 0.12)


def squawk(r):
    """A chicken has been hit by lightning."""
    b = silence(0.9)
    for at, f, z, long, g in ((0.0, 900, 1650, 0.16, 1.0), (0.16, 1600, 800, 0.4, 0.9), (0.5, 760, 540, 0.12, 0.4), (0.64, 700, 500, 0.12, 0.3)):
        add(b, tone(long, f, z, decay=5, attack=0.01, fm=3.2, ratio=0.5, fm_decay=1.5), at, g)
        add(b, noise(r, long, f * 2, z * 2, 3, decay=6, attack=0.01), at, g * 0.5)
    return reverb(b, 0.18)


def snore(r):
    """Something small has fallen asleep."""
    b = silence(1.5)
    add(b, noise(r, 0.7, 260, 420, 5, decay=1.2, attack=0.35), 0.0, 1.0)
    for i in range(18):
        add(b, tone(0.04, 95 + i, decay=30, attack=0.004, fm=1.5), 0.05 + i * 0.034, 0.5)
    add(b, tone(0.55, 900, 640, decay=3, attack=0.12), 0.82, 0.35)
    return reverb(b, 0.15)


def scrub(r):
    b = silence(0.3)
    add(b, noise(r, 0.24, 1700, 2900, 1.6, decay=8, attack=0.05))
    add(b, tone(0.12, 1900, 2500, decay=16, attack=0.03), 0.06, 0.12)
    return b


def reel(r):
    """Line off a reel."""
    b = silence(0.9)
    at = 0.0
    for i in range(26):
        add(b, tone(0.02, 2500, 2100, decay=140, attack=0.001, fm=1.0, ratio=1.6), at, 0.7)
        add(b, noise(r, 0.012, 3300, decay=200), at, 0.5)
        at += 0.02 + i * 0.0009
    return reverb(b, 0.08)


def plop(r):
    b = silence(0.6)
    add(b, tone(0.16, 300, 900, decay=17, attack=0.004), gain=1.0)
    add(b, tone(0.1, 520, 1300, decay=26, attack=0.004), 0.13, 0.5)
    add(b, noise(r, 0.3, 1600, 700, 0.8, decay=14, attack=0.01), 0.02, 0.35)
    return reverb(b, 0.2)


def leviathan(r):
    """Very large, very far out, and it has noticed you."""
    b = silence(4.6)
    for k, (at, f, z, long, g) in enumerate(((0.0, 62, 47, 2.6, 1.0), (1.3, 93, 58, 2.8, 0.8))):
        for h, v in ((1, 1.0), (1.5, 0.35), (2.02, 0.5), (3.01, 0.25)):
            add(b, tone(long, f * h, z * h, decay=0.7, attack=0.5, fm=2.2, ratio=0.5, fm_decay=0.4), at, g * v)
    add(b, tone(2.4, 330, 210, decay=1.0, attack=0.6, fm=1.1, ratio=0.5, fm_decay=0.3), 1.2, 0.22)
    add(b, noise(r, 3.0, 260, 120, 1.2, "low", decay=0.9, attack=0.7), 0.3, 0.6)
    return reverb(b, 0.5, 0.88)


def surf(_):
    """Waves on a beach, for ever."""
    length, channels = 24.0, []
    for side in (0, 1):
        r = random.Random(70 + side)
        low = band = deep = 0.0
        b = []
        for i in range(int((length + 2) * SR)):
            t = i / SR
            swell = 0.0
            for period, shift, much in ((8.0, 0.1 * side, 1.0), (6.0, 0.4 + 0.08 * side, 0.7), (4.8, 0.7, 0.35)):
                p = (t / period + shift) % 1.0
                swell += much * (p / 0.35) ** 2 if p < 0.35 else much * math.exp(-(p - 0.35) * 5.5)
            f = 2 * math.sin(math.pi * (340 + 900 * min(1.0, swell)) / SR)
            low += f * band
            band += f * (r.uniform(-1, 1) - low - 1.3 * band)
            deep += 0.03 * (r.uniform(-1, 1) - deep)
            b.append((band * 0.3 + low * 0.25) * (0.12 + 0.55 * swell) + deep * (0.3 + 0.5 * swell))
        channels.append(seamless(b, 2.0))
    return channels


def taiko(r):
    """A big drum, and you were just standing on it."""
    b = silence(1.4)
    add(b, tone(1.1, 128, 58, decay=5, attack=0.001, fm=0.8, ratio=1.6, fm_decay=20), gain=1.0)
    add(b, noise(r, 0.1, 600, 200, 0.8, "low", decay=30), gain=0.9)
    add(b, noise(r, 0.03, 2600, 1200, 1, decay=80), gain=0.4)
    return reverb(b, 0.3)


def oni(r):
    """Something large has noticed you."""
    b = silence(1.9)
    for part, g in ((1.0, 1.0), (1.51, 0.6), (2.02, 0.45)):
        add(b, tone(1.5, 92 * part, 55 * part, decay=1.6, attack=0.08, fm=4.5, ratio=0.49, fm_decay=0.8), gain=g)
    add(b, noise(r, 1.3, 700, 260, 1.6, decay=2.2, attack=0.08), gain=0.8)
    return reverb(b, 0.35)


def meow(r):
    """From a cat of two tonnes."""
    b = silence(1.5)
    for part, g in ((1.0, 0.9), (2.0, 0.5), (3.0, 0.3)):
        add(b, tone(0.35, 250 * part, 400 * part, decay=1, attack=0.05, fm=1.3, ratio=1, fm_decay=0.8), 0, g)
        add(b, tone(0.8, 400 * part, 215 * part, decay=2.2, attack=0.02, fm=1.6, ratio=1, fm_decay=0.8), 0.33, g)
    return reverb(b, 0.35)


def yip(r):
    """A fox in the dark, laughing."""
    b = silence(1.3)
    for i, f in enumerate((780, 900, 690)):
        for part, g in ((1.0, 0.8), (2.01, 0.4)):
            add(b, tone(0.17, f * part, f * part * 1.5, decay=9, attack=0.01, fm=1.8, ratio=0.5, fm_decay=3), i * 0.17, g)
    return reverb(b, 0.5)


def coo(r):
    """A monkey, up to its neck in warm water, agrees."""
    b = silence(1.2)
    for at, long, a, z in ((0.0, 0.26, 410, 560), (0.3, 0.5, 560, 430)):
        for part, g in ((1.0, 0.9), (2.0, 0.2)):
            add(b, tone(long, a * part, z * part, decay=2, attack=0.05, fm=0.4, ratio=1), at, g)
    return reverb(b, 0.35)


def baa(r):
    """A sheep has an opinion."""
    b = silence(0.95)
    long = 0.62
    for i in range(16):  # it wobbles
        at = i * long / 16
        f = 330 - 5 * i + (14 if i % 2 else -14)
        add(b, tone(0.07, f, f - 6, decay=7, attack=0.012, fm=2.4, ratio=1, fm_decay=1), at, 0.8 if i else 0.4)
        add(b, noise(r, 0.06, 1100, 900, 5, decay=9, attack=0.01), at, 0.35)
    return reverb(b, 0.2)


def gull(r):
    """Mine, says a gull."""
    b = silence(1.7)
    for at, long, f, z, g in ((0.0, 0.42, 1250, 860, 1.0), (0.46, 0.2, 1330, 960, 0.7), (0.7, 0.19, 1300, 930, 0.6), (0.93, 0.18, 1240, 880, 0.45)):
        add(b, tone(0.07, f * 0.75, f, decay=1, attack=0.03, fm=1.4, ratio=1, fm_decay=1), at, g * 0.6)
        add(b, tone(long, f, z, decay=3, attack=0.02, fm=1.7, ratio=1, fm_decay=1), at + 0.05, g)
        add(b, noise(r, long, f * 2, z * 2, 4, decay=4, attack=0.03), at + 0.05, g * 0.3)
    return reverb(b, 0.4)


def flap(r):
    """An umbrella opens in your face."""
    b = silence(0.5)
    add(b, noise(r, 0.14, 500, 2200, 1.2, decay=16, attack=0.01), gain=1.0)
    add(b, tone(0.16, 180, 90, decay=20, attack=0.002), 0.05, 0.6)
    return reverb(b, 0.15)


def coin(r):
    b = silence(0.8)
    for i, f in enumerate((1318, 1976)):
        add(b, tone(0.6, f, decay=7, fm=0.7, ratio=3.01), i * 0.08, 0.5)
    return reverb(b, 0.2)


def voyage(r):
    """A choir with every voice on a note of its own, climbing, until you are through."""
    length, channels = 4.2, []
    voices = []
    for i in range(20):
        note = 196 * 2 ** ((i * 0.62 + r.uniform(-0.2, 0.2)) / 12)  # a semitone and a bit apart, all at once
        voices.append((note, r.uniform(0.1, 1.1), r.uniform(3.5, 6.0), r.uniform(0, TAU), i / 19))
    for side in (0, 1):
        b = silence(length)
        for f, late, wobble, turn, pan in voices:
            gain = math.sqrt(pan if side else 1 - pan)
            phase = 0.0
            tops = [(h, math.exp(-((f * h - 750) / 420) ** 2) + 0.7 * math.exp(-((f * h - 1250) / 260) ** 2) + 0.25 / h) for h in range(1, 7)]
            for i in range(int(late * SR), len(b)):
                t = i / SR
                rise = 1 + 0.35 * max(0.0, t - 1.0) / 2.2 * (0.4 + 0.6 * pan)
                phase += f * rise * (1 + 0.006 * math.sin(TAU * wobble * t + turn)) / SR
                env = min(1.0, (t - late) / 0.9) * (min(1.0, max(0.0, (3.25 - t) / 0.35)) if t > 2.9 else 1.0)
                if env:
                    b[i] += sum(a * math.sin(TAU * h * phase) for h, a in tops) * env * gain * 0.1
        add(b, noise(r, 3.1, 180, 3800, 1.4, decay=-0.5, attack=1.6), gain=0.12)
        add(b, tone(3.2, 44, 66, decay=0.1, attack=0.8, fm=1.2, ratio=0.5, fm_decay=0.1), gain=0.6)
        add(b, tone(0.9, 90, 32, decay=4, attack=0.002), 2.95, 0.9)
        channels.append(reverb(b, 0.4, 0.82, spread=23 * side))
    return channels


def portal(r):
    b = silence(1.8)
    add(b, noise(r, 1.4, 250, 1900, 1.6, decay=2.2, attack=0.25), gain=0.7)
    add(b, tone(1.4, 110, 660, decay=2.2, attack=0.2, fm=2.5, ratio=1.5, fm_decay=1), gain=0.5)
    return reverb(b, 0.45)


def rubble(r, b, count, span, gain):
    for _ in range(count):
        add(b, noise(r, 0.06, r.uniform(250, 900), decay=45), r.uniform(0, span), r.uniform(0.3, 1) * gain)


def leap(r):
    b = silence(0.8)
    for at in (0, 0.09):  # a croak, then a spring
        add(b, tone(0.12, 95, 140, decay=9, attack=0.01, fm=5, ratio=0.5), at, 0.7)
    add(b, tone(0.4, 180, 720, decay=5, attack=0.01, fm=1.5, ratio=1.5), 0.12, 0.5)
    add(b, noise(r, 0.4, 300, 1800, 1.5, decay=6, attack=0.05), 0.12, 0.35)
    return reverb(b, 0.12)


def clash(r):
    """Two spells grinding into each other: a crack, then a ringing blade."""
    b = silence(1.3)
    add(b, noise(r, 0.09, 3200, 900, 0.8, decay=35, attack=0.0005), gain=1.2)
    for i, f in enumerate((620, 937, 1410, 2230)):
        add(b, tone(0.9, f, f * 0.94, decay=5 + i * 1.5, attack=0.001, fm=2.2, ratio=1.41, fm_decay=9), 0.005, 0.4)
    add(b, noise(r, 0.5, 1200, 4200, 2.0, decay=8, attack=0.01), 0.03, 0.5)
    return reverb(b, 0.35)


def hop(r):
    b = silence(0.9)
    add(b, tone(0.3, 240, 620, decay=6, attack=0.005, fm=1.2, ratio=2.0), gain=0.6)
    for i, f in enumerate((880, 1320)):
        add(b, tone(0.6, f, decay=7, fm=0.8, ratio=3.0), 0.04 + i * 0.06, 0.35)
    add(b, noise(r, 0.35, 700, 2600, 1.5, decay=8, attack=0.03), gain=0.4)
    return reverb(b, 0.3)


def void(r):
    """Two seconds of everything being sucked in."""
    b = silence(2.5)
    for i in range(36):  # quicker and louder towards the end
        t = i / 36
        add(b, tone(0.16, 60 + 120 * t * t, 48, decay=9, attack=0.03, fm=2.0, ratio=0.5), 2.2 * t ** 0.75, 0.25 + 0.5 * t)
        add(b, noise(r, 0.2, 260 + 1900 * t * t, 200 + 1200 * t, 1.6, decay=8, attack=0.05), 2.2 * t ** 0.75, 0.15 + 0.5 * t)
    return reverb(b, 0.3)


def page(r):
    b = silence(0.45)
    add(b, noise(r, 0.3, 1500, 4200, 1.2, decay=7, attack=0.08), gain=0.8)
    add(b, noise(r, 0.12, 2600, 900, 1.5, decay=22), 0.22, 0.7)
    return b


def scratch(r):
    """One stroke of a quill, and a spark off its point."""
    b = silence(0.2)
    add(b, noise(r, 0.07, 1800, 3600, 1.6, decay=30, attack=0.01), gain=0.9)
    add(b, tone(0.12, 1900, 2300, decay=40, fm=0.5, ratio=2.7), 0.01, 0.22)
    return b


def cast_boulder(r):
    b = silence(0.8)
    add(b, noise(r, 0.6, 140, 420, 0.8, "low", decay=5, attack=0.08))
    add(b, tone(0.4, 70, 130, decay=6, fm=1.5, ratio=0.5), gain=0.7)
    rubble(r, b, 10, 0.4, 0.5)
    return b


def hit_boulder(r):
    b = silence(1.2)
    add(b, tone(0.6, 85, 30, decay=6, fm=2, ratio=0.5))
    add(b, noise(r, 0.4, 700, 120, 0.8, "low", decay=9), gain=0.9)
    rubble(r, b, 24, 0.7, 0.6)
    return reverb(b, 0.15)


def stone_skin(r):
    b = silence(1.0)
    for i in range(5):
        add(b, tone(0.2, r.uniform(90, 160), 60, decay=18, fm=2, ratio=0.7), i * 0.09, 0.7)
        add(b, noise(r, 0.08, r.uniform(400, 800), decay=35), i * 0.09, 0.7)
    return reverb(b, 0.2)


def quake(r):
    b = silence(2.0)
    add(b, tone(1.6, 48, 30, decay=2.2, attack=0.02, fm=2.5, ratio=0.4, fm_decay=2))
    add(b, noise(r, 1.7, 160, 70, 0.8, "low", decay=2.4), gain=1.0)
    rubble(r, b, 40, 1.4, 0.5)
    return b


def cast_air_slash(r):
    b = silence(0.5)
    add(b, noise(r, 0.4, 900, 3000, 2.2, decay=8, attack=0.03))
    add(b, noise(r, 0.3, 2800, 700, 2.5, decay=9, attack=0.08), 0.06, 0.6)
    return b


def hit_air_slash(r):
    b = silence(0.7)
    add(b, noise(r, 0.5, 1600, 200, 1.2, decay=8))
    add(b, tone(0.25, 180, 60, decay=13), gain=0.7)
    return b


def whirlwind(r):
    b = silence(2.2)
    for i in range(5):
        add(b, noise(r, 0.75, 350 + 90 * i, 1300 + 150 * i, 2.2, decay=2.5, attack=0.25), i * 0.32, 0.8 - i * 0.12)
    return reverb(b, 0.2)


def rune_shield(r):
    b = silence(1.3)
    for i, f in enumerate((392, 523, 698, 932)):
        add(b, tone(0.9, f, decay=4, attack=0.02, fm=1.4, ratio=2.01), i * 0.07, 0.45)
    add(b, noise(r, 0.6, 500, 2200, 2, decay=5, attack=0.1), gain=0.35)
    return reverb(b, 0.35)


def cast_soul_drain(r):
    b = silence(1.2)
    for f in (110, 116.5, 164.8):
        add(b, tone(1.0, f * 1.3, f, decay=3, attack=0.12, fm=2.5, ratio=1.02, fm_decay=2), gain=0.45)
    add(b, noise(r, 0.8, 500, 200, 3, decay=4, attack=0.15), gain=0.5)
    return reverb(b, 0.4)


def hit_soul_drain(r):
    b = silence(1.2)
    add(b, tone(0.9, 440, 90, decay=4, fm=3, ratio=1.05, fm_decay=3), gain=0.7)
    add(b, noise(r, 0.6, 250, 1600, 2.5, decay=5, attack=0.1), gain=0.5)
    return reverb(b, 0.4)


def cast_bloodthorn(r):
    b = silence(1.3)
    add(b, noise(r, 1.0, 300, 110, 0.9, "low", decay=3, attack=0.05), gain=0.8)
    for i in range(11):  # wood cracking its way up, further and further off
        at = 0.03 + i * 0.09
        add(b, noise(r, 0.06, r.uniform(900, 2200), decay=50), at, 0.7 - i * 0.045)
        add(b, tone(0.09, r.uniform(150, 230), 80, decay=28, fm=2, ratio=0.7), at, 0.6 - i * 0.04)
    return reverb(b, 0.12)


def hit_bloodthorn(r):
    b = silence(0.9)
    add(b, tone(0.3, 160, 55, decay=12, fm=2, ratio=0.6))
    for i in range(7):
        add(b, noise(r, 0.07, r.uniform(1100, 3000), decay=45), r.uniform(0, 0.12), 0.6)
    add(b, noise(r, 0.35, 400, 1500, 3, decay=9, attack=0.1), 0.15, 0.55)  # and a sip
    return reverb(b, 0.12)


def briar(r):
    b = silence(0.8)
    for i in range(12):
        add(b, noise(r, 0.08, r.uniform(1500, 4200), decay=35), i * 0.035 + r.uniform(0, 0.02), 0.45)
    add(b, tone(0.45, 130, 210, decay=7, attack=0.04, fm=3, ratio=0.51), gain=0.5)  # a creak
    return reverb(b, 0.12)


def snapjaw(r):
    b = silence(0.8)
    add(b, noise(r, 0.2, 500, 160, 0.9, "low", decay=16), gain=0.8)
    add(b, tone(0.4, 120, 380, decay=6, attack=0.05, fm=1.5, ratio=0.5), 0.12, 0.6)
    add(b, tone(0.12, 520, 300, decay=22, fm=1), 0.5, 0.5)
    return reverb(b, 0.12)


def snap(r):
    b = silence(0.9)
    add(b, noise(r, 0.05, 2600, decay=60))
    add(b, tone(0.16, 300, 70, decay=20, fm=2, ratio=0.7), gain=1.0)
    for at in (0.28, 0.45, 0.62):  # munch
        add(b, noise(r, 0.09, 500, 250, 1.2, decay=25), at, 0.55)
    return b


def cloak(r):
    b = silence(1.3)
    add(b, noise(r, 1.0, 2600, 200, 1.8, decay=3, attack=0.1), gain=0.6)
    add(b, tone(1.0, 330, 110, decay=3, attack=0.08, fm=1.5, ratio=1.01), gain=0.5)
    return reverb(b, 0.45)


def swap(r):
    b = silence(1.0)
    add(b, tone(0.4, 200, 1400, decay=4, attack=0.05, fm=2, ratio=1.5), gain=0.5)
    add(b, tone(0.45, 1400, 200, decay=5, fm=2, ratio=1.5), 0.2, 0.6)
    return reverb(b, 0.35)


def deflect(r):
    b = silence(0.6)
    add(b, noise(r, 0.3, 600, 2800, 2, decay=9), gain=0.8)
    add(b, tone(0.4, 700, 1500, decay=9, fm=1.2, ratio=2.4), gain=0.5)
    return reverb(b, 0.25)


def critical(r):
    b = silence(1.3)
    for i, f in enumerate((1175, 1760, 2349, 3520)):
        add(b, tone(0.9, f, decay=5, fm=1.2, ratio=3.5), i * 0.045, 0.45)
    add(b, noise(r, 0.4, 1200, 3100, 2, decay=6, attack=0.08), gain=0.25)
    return reverb(b, 0.35)


def critical_hit(r):
    b = silence(1.1)
    add(b, tone(0.6, 95, 32, decay=6, fm=2, ratio=0.5))
    add(b, noise(r, 0.12, 2600, 700, 0.8, "high", decay=28), gain=0.5)
    add(b, tone(0.8, 1480, decay=6, fm=2.2, ratio=1.41), gain=0.4)
    return reverb(b, 0.25)


def fizzle(r):
    b = silence(0.6)
    add(b, noise(r, 0.5, 2200, 350, 1.2, decay=7), gain=0.7)
    add(b, tone(0.35, 330, 140, decay=8, fm=1.5, ratio=0.5), gain=0.5)
    return b


def hurt(r):
    b = silence(0.4)
    add(b, tone(0.3, 170, 55, decay=12, fm=1.5, ratio=0.7))
    add(b, noise(r, 0.12, 900, 300, 1, "low", decay=30), gain=0.8)
    return b


def blocked(r):
    b = silence(0.8)
    for f, g in ((640, 0.6), (1013, 0.4), (1720, 0.3)):
        add(b, tone(0.7, f, decay=8, fm=1.8, ratio=1.41), gain=g)
    return reverb(b, 0.2)


def step(r):
    b = silence(0.22)
    add(b, tone(0.09, r.uniform(85, 110), 50, decay=35), gain=0.7)
    add(b, noise(r, 0.14, r.uniform(500, 800), 250, 0.9, "low", decay=28), gain=0.6)
    for _ in range(5):  # leaf crunch
        add(b, noise(r, 0.025, r.uniform(1500, 3000), decay=110), r.uniform(0.0, 0.09), 0.3)
    return b


def round_start(r):
    b = silence(2.6)
    for ratio, g, d in ((1, 1, 1.6), (2.02, 0.5, 2.2), (2.74, 0.4, 3), (4.1, 0.2, 5)):
        add(b, tone(2.5, 110 * ratio, decay=d, fm=0.9, ratio=1.41, fm_decay=3), gain=g)
    add(b, noise(r, 0.08, 900, decay=40), gain=0.4)
    return reverb(b, 0.3)


def melody(notes, length, gap):
    b = silence(length)
    for i, f in enumerate(notes):
        last = i == len(notes) - 1
        for mult, g in ((1, 0.5), (0.5, 0.3)):
            add(b, tone(1.6 if last else 0.6, f * mult, decay=2 if last else 5, fm=1.0, ratio=3), i * gap, g)
    return reverb(b, 0.35)


def win(r):
    return melody((440, 587, 740, 880, 1175), 2.6, 0.13)


def lose(r):
    return melody((440, 415, 349, 294), 2.8, 0.22)


# --- Loops ---

def seamless(buf, fade):
    """Folds the extra tail back into the start so the loop has no click."""
    n = len(buf) - int(fade * SR)
    for i in range(len(buf) - n):
        k = i / (len(buf) - n)
        buf[i] = buf[i] * math.sqrt(k) + buf[n + i] * math.sqrt(1 - k)
    return buf[:n]


def draw_loop(r):
    b = silence(2.0)
    for _ in range(46):
        f = r.choice((1175, 1397, 1760, 2093, 2349, 2794))
        add(b, tone(0.35, f, decay=9, attack=0.02, fm=0.5, ratio=2.0), r.uniform(0, 2), r.uniform(0.1, 0.3), True)
    return reverb(b, 0.35, loop=True)


def ambience(_):
    length, channels = 30.0, []
    for side in (0, 1):
        r = random.Random(50 + side)
        low = band = slow = 0.0
        b = []
        for i in range(int((length + 2) * SR)):
            t = i / SR
            gust = 0.55 + 0.3 * math.sin(TAU * t * 3 / length + side) + 0.15 * math.sin(TAU * t * 7 / length)
            f = 2 * math.sin(math.pi * (220 + 380 * gust) / SR)
            low += f * band
            band += f * (r.uniform(-1, 1) - low - 0.9 * band)
            slow += 0.02 * (r.uniform(-1, 1) - slow)
            b.append(band * gust * 0.16 + slow * 0.5)
        channels.append(seamless(b, 2.0))
    r = random.Random(9)

    def place(sound, at, pan, gain):
        add(channels[0], sound, at, gain * math.sqrt(1 - pan), True)
        add(channels[1], sound, at, gain * math.sqrt(pan), True)

    for pitch, pan, every in ((4100, 0.15, 1.5), (3650, 0.8, 2.5)):  # crickets
        for k in range(int(length / every)):
            if r.random() < 0.25:
                continue
            at = k * every + r.uniform(0, 0.3)
            for p in range(4):
                place(tone(0.045, pitch, decay=20, attack=0.012), at + p * 0.06, pan, 0.045)
    for at, pan, f in ((6.5, 0.85, 370), (21.0, 0.2, 340)):  # owls
        hoots = silence(2.6)
        for start, dur in ((0, 0.28), (0.45, 0.16), (0.68, 0.7)):
            add(hoots, tone(dur, f, f * 0.93, decay=1.5, attack=0.06), start, 0.6)
        place(reverb(hoots, 0.55, 0.85), at, pan, 0.16)
    return channels


NOTE = {n: i for i, n in enumerate(("C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "Bb", "B"))}


def hz(name):
    return 440.0 * 2 ** ((NOTE[name[:-1]] + 12 * (int(name[-1]) + 1) - 69) / 12)


def music(_):
    """A crooked little waltz in D minor: bells over plucked bass and a soft pad."""
    beat = 60 / 104
    chords = {"Dm": ("D", "F", "A"), "Gm": ("G", "Bb", "D"), "A": ("A", "C#", "E"),
              "Bb": ("Bb", "D", "F"), "F": ("F", "A", "C"), "C": ("C", "E", "G")}
    bars = "Dm Dm Gm A Dm Bb Gm A F C Gm Dm Bb Gm A Dm".split() * 2
    # One entry per bar: (beat, note). The second half answers an octave lower with gaps.
    tune = [
        ((0, "A5"), (1, "F5"), (2, "D5")), ((0, "E5"), (0.5, "F5"), (1, "E5"), (2, "D5")),
        ((0, "Bb5"), (1, "G5"), (2, "D5")), ((0, "C#5"), (1.5, "E5"), (2, "A5")),
        ((0, "A5"), (1, "F5"), (2, "D5")), ((0, "F5"), (1, "D5"), (2, "Bb4")),
        ((0, "G5"), (0.5, "A5"), (1, "G5"), (2, "Bb4")), ((0, "A4"), (1, "C#5"), (2, "E5")),
        ((0, "C6"), (1, "A5"), (2, "F5")), ((0, "E5"), (1, "G5"), (2, "C6")),
        ((0, "Bb5"), (0.5, "A5"), (1, "G5"), (2, "D5")), ((0, "F5"), (1, "E5"), (2, "D5")),
        ((0, "D5"), (1, "F5"), (2, "Bb5")), ((0, "A5"), (1, "G5"), (2, "D5")),
        ((0, "E5"), (1, "C#5"), (1.5, "D5"), (2, "E5")), ((0, "D5"),)]
    r = random.Random(3)
    total = len(bars) * 3 * beat
    left, right = silence(total), silence(total)

    def play(sound, at, pan, gain):
        add(left, sound, at, gain * math.sqrt(1 - pan), True)
        add(right, sound, at, gain * math.sqrt(pan), True)

    for bar, chord in enumerate(bars):
        at = bar * 3 * beat
        a, b, c = chords[chord]
        second = bar >= 16
        play(tone(0.9, hz(a + "2"), decay=3.5, fm=1.2, ratio=1, fm_decay=9), at, 0.5, 0.5)
        for k in (1, 2):
            for n, pan in ((b, 0.35), (c, 0.65)):
                play(tone(0.4, hz(n + "3"), decay=9, fm=1.4, ratio=2), at + k * beat + r.uniform(0, 0.012), pan, 0.15)
        for n, pan in ((a, 0.2), (b, 0.5), (c, 0.8)):
            f = hz(n + "4") / 2
            play(tone(3 * beat + 0.5, f * r.uniform(0.997, 1.003), decay=0.35, attack=0.7), at, pan, 0.07)
        for k, n in tune[bar % 16]:
            if second and k in (0.5, 1.5):
                continue
            f = hz(n) / (2 if second else 1)
            play(tone(1.4, f, decay=3.2, fm=1.3, ratio=3.98 if not second else 2, fm_decay=6),
                 at + k * beat + r.uniform(0, 0.015), 0.4 if k % 2 else 0.6, 0.24)
        if second and bar % 2:  # high sparkle answering the low tune
            for k, n in enumerate((a, b, c)):
                play(tone(0.7, hz(n + "6"), decay=7, fm=0.6, ratio=3), at + (1.5 + k * 0.5) * beat, 0.8, 0.07)
    return [reverb(left, 0.3, 0.82, 0, True), reverb(right, 0.3, 0.82, 23, True)]


def whistle(seconds, freq):
    """A lonely human whistle: nearly a sine, sliding up to the note, with vibrato and breath."""
    out, phase, r = [], 0.0, random.Random(freq)
    n = int(seconds * SR)
    for i in range(n):
        t = i / SR
        wobble = 1 + 0.007 * min(1.0, t / 0.4) * math.sin(TAU * 5.6 * t)
        phase += freq * wobble * (1 - 0.05 * math.exp(-t * 28)) / SR
        env = min(1.0, t / 0.05) * min(1.0, (n - i) / (0.09 * SR))
        out.append((math.sin(TAU * phase) + 0.05 * r.uniform(-1, 1)) * env)
    return out


def showdown(_):
    """High Moon: a gallop, a twanging guitar, then a whistle over ghostly voices."""
    beat = 60 / 108
    bars = [("A", "C", "E"), ("A", "C", "E"), ("F", "A", "C"), ("G", "B", "D"),
            ("C", "E", "G"), ("A", "C", "E"), ("E", "G#", "B"), ("A", "C", "E")] * 2
    # One entry per bar: (beat, length, note)
    tune = [
        ((0, 1.5, "A4"), (1.5, 0.5, "C5"), (2, 2, "E5")), ((0, 0.5, "D5"), (0.5, 0.5, "E5"), (1, 0.5, "D5"), (1.5, 0.5, "C5"), (2, 2, "A4")),
        ((0, 1.5, "F5"), (1.5, 0.5, "E5"), (2, 2, "C5")), ((0, 1, "B4"), (1, 1, "D5"), (2, 2, "G5")),
        ((0, 3, "E5"), (3, 1, "G5")), ((0, 1.5, "A5"), (1.5, 0.5, "G5"), (2, 2, "E5")),
        ((0, 1, "D5"), (1, 1, "C5"), (2, 1, "B4"), (3, 1, "G#4")), ((0, 3.5, "A4"),)]
    r = random.Random(5)
    total = len(bars) * 4 * beat
    left, right = silence(total), silence(total)

    def play(sound, at, pan, gain):
        add(left, sound, at, gain * math.sqrt(1 - pan), True)
        add(right, sound, at, gain * math.sqrt(pan), True)

    for bar, (a, b, c) in enumerate(bars):
        at, second = bar * 4 * beat, bar >= 8
        for k in range(4):  # hooves: dum, da-da
            play(tone(0.5, hz(a + "2") if k % 2 == 0 else hz(c + "2"), decay=6, fm=1.4, ratio=1, fm_decay=12), at + k * beat, 0.5, 0.42)
            for off in (0.5, 0.75):
                play(tone(0.16, hz(a + "3"), decay=22, fm=2, ratio=2), at + (k + off) * beat, 0.35, 0.16)
                play(noise(r, 0.06, 2600, 1500, 1.5, decay=45), at + (k + off) * beat, 0.65, 0.10)
            if k % 2:  # strummed chord
                for i, n in enumerate((a, b, c)):
                    play(tone(0.5, hz(n + "4"), decay=8, fm=2.2, ratio=1, fm_decay=9), at + k * beat + i * 0.012, 0.7, 0.09)
        for i, n in enumerate((a, b, c)):  # voices
            for drift in (0.996, 1.004):
                play(tone(4 * beat + 0.5, hz(n + "4") * drift, decay=0.25, attack=0.6, fm=0.35, ratio=1, fm_decay=0.1), at, 0.2 + 0.3 * i, 0.07 if second else 0.03)
        for k, length, n in tune[bar % 8]:
            if second:
                play(whistle(length * beat * 0.96, hz(n) * 2), at + k * beat, 0.45, 0.2)
            else:
                play(tone(length * beat + 0.9, hz(n) / 2, decay=2.2, fm=3.2, ratio=1, fm_decay=5), at + k * beat, 0.4, 0.36)
        if bar % 4 == 0:  # the chapel bell
            play(tone(4.0, 220, decay=1.1, fm=2.2, ratio=2.76, fm_decay=1.5), at, 0.75, 0.2)
        if bar % 8 == 7:  # a whip crack before the tune comes round
            play(noise(r, 0.12, 900, 6000, 1.2, decay=30), at + 3 * beat, 0.3, 0.45)
    return [reverb(left, 0.32, 0.84, 0, True), reverb(right, 0.32, 0.84, 23, True)]


def gladiators(_):
    """Spellosseum: war drums and a grinding low march, then horns over a choir. In E with a flat second."""
    beat = 60 / 92
    roots = ["E", "E", "F", "E", "E", "G", "F", "E"] * 2
    chords = {"E": ("E", "G", "B"), "F": ("F", "A", "C"), "G": ("G", "B", "D")}
    tune = [
        ((0, 1.5, "E4"), (1.5, 0.5, "F4"), (2, 2, "G4")), ((0, 1, "F4"), (1, 1, "E4"), (2, 2, "B3")),
        ((0, 1.5, "F4"), (1.5, 0.5, "G4"), (2, 2, "A4")), ((0, 1, "G4"), (1, 1, "F4"), (2, 2, "E4")),
        ((0, 1.5, "E4"), (1.5, 0.5, "G4"), (2, 2, "B4")), ((0, 1, "D5"), (1, 1, "B4"), (2, 2, "G4")),
        ((0, 0.75, "A4"), (0.75, 0.75, "G4"), (1.5, 0.5, "F4"), (2, 1, "A4"), (3, 1, "F4")), ((0, 3.5, "E4"),)]
    r = random.Random(12)
    total = len(roots) * 4 * beat
    left, right = silence(total), silence(total)

    def play(sound, at, pan, gain):
        add(left, sound, at, gain * math.sqrt(1 - pan), True)
        add(right, sound, at, gain * math.sqrt(pan), True)

    def drum(at, gain, pitch=1.0, pan=0.5):
        play(tone(0.7, 118 * pitch, 44 * pitch, decay=7), at, pan, gain)
        play(noise(r, 0.09, 700 * pitch, 260, 0.9, "low", decay=38), at, pan, gain * 0.7)

    def horn(length, freq):  # brass: the brightness swells in after the note
        n, out, phase = int(length * SR), [], 0.0
        for i in range(n):
            t = i / SR
            phase += freq * (1 + 0.004 * min(1.0, t * 2) * math.sin(TAU * 5.1 * t) - 0.02 * math.exp(-t * 30)) / SR
            bright = 1.9 * (1 - math.exp(-t * 9)) * math.exp(-t * 0.5)
            env = min(1.0, t / 0.045) * min(1.0, (n - i) / (0.1 * SR))
            out.append(math.sin(TAU * phase + bright * math.sin(TAU * phase)) * env)
        return out

    for bar, root in enumerate(roots):
        at, second = bar * 4 * beat, bar >= 8
        for k, gain, pitch in ((0, 0.75, 1), (0.75, 0.32, 1.5), (1.5, 0.5, 1), (2, 0.62, 1), (2.75, 0.3, 1.5), (3, 0.4, 1.5), (3.5, 0.36, 1.9)):
            drum(at + k * beat, gain, pitch, 0.5 if pitch == 1 else 0.7)
        if bar % 4 == 3:  # a roll into the next line
            for k in range(8):
                drum(at + (3 + k / 8) * beat, 0.1 + 0.04 * k, 2.1, 0.3)
        for k in range(8):  # the march: oars, or chains
            play(tone(0.36, hz(root + "2") * (1 if k % 4 else 0.5), decay=6, fm=2.6, ratio=1, fm_decay=9), at + k * beat / 2, 0.42, 0.34 if k % 2 == 0 else 0.2)
        for k in (1, 3):
            play(noise(r, 0.3, 5200, 3600, 2.5, decay=13), at + k * beat, 0.25, 0.09)
            for f in (1310, 2140):  # sword on shield
                play(tone(0.4, f, decay=13, fm=1.6, ratio=1.41), at + k * beat, 0.72, 0.05)
        for i, n in enumerate(chords[root]):  # the dead, humming
            for drift in (0.995, 1.005):
                play(tone(4 * beat + 0.6, hz(n + "3") * drift, decay=0.2, attack=0.7, fm=0.6, ratio=2, fm_decay=0.1), at, 0.15 + 0.35 * i, 0.085 if second else 0.045)
        for k, length, n in tune[bar % 8]:
            if not second and bar % 2:
                continue  # the first time round only every other line is answered
            play(horn(length * beat * 0.95, hz(n) / 2), at + k * beat, 0.42, 0.26)
            if second:
                play(horn(length * beat * 0.95, hz(n) * 0.999), at + k * beat + 0.012, 0.62, 0.17)
        if bar % 8 == 0:
            play(tone(5.0, 82.4, decay=0.9, fm=3.0, ratio=1.41, fm_decay=1.2), at, 0.5, 0.35)
    return [reverb(left, 0.3, 0.84, 0, True), reverb(right, 0.3, 0.84, 23, True)]


def shrine(_):
    """The Monkey Road, the old part: koto and a bamboo flute over slow drums. In E, in the scale of In Sen."""
    beat = 60 / 84
    scale = ["E", "F", "A", "B", "D"]
    r = random.Random(21)
    bars = 16
    total = bars * 4 * beat
    left, right = silence(total), silence(total)

    def play(sound, at, pan, gain):
        add(left, sound, at, gain * math.sqrt(1 - pan), True)
        add(right, sound, at, gain * math.sqrt(pan), True)

    def pluck(name, at, pan, gain, long=2.2):
        f = hz(name)
        play(tone(long, f * 1.012, f, decay=2.6, attack=0.002, fm=2.6, ratio=2.0, fm_decay=11), at, pan, gain)
        play(tone(0.05, f * 5.1, decay=60, attack=0.001), at, pan, gain * 0.3)

    def flute(length, freq):
        n, out, phase, low = int(length * SR), [], 0.0, 0.0
        for i in range(n):
            t = i / SR
            bend = 1 - 0.06 * math.exp(-t * 7) + 0.011 * min(1.0, t / 0.5) * math.sin(TAU * 4.6 * t)
            phase += freq * bend / SR
            low += 0.25 * (r.uniform(-1, 1) - low)
            env = min(1.0, t / 0.09) * min(1.0, (n - i) / (0.25 * SR))
            out.append((math.sin(TAU * phase) + 0.22 * math.sin(2 * TAU * phase) + low * 0.55 * (0.5 + math.exp(-t * 9))) * env)
        return out

    riff = [((0, "E4"), (0.5, "B4"), (1, "E5"), (1.5, "F5"), (2, "E5"), (3, "B4")), ((0, "A4"), (0.5, "B4"), (1, "D5"), (2, "B4"), (2.5, "A4"), (3, "F4")),
            ((0, "E4"), (0.5, "A4"), (1, "B4"), (1.5, "E5"), (2, "D5"), (3, "B4")), ((0, "F4"), (1, "E4"), (2, "B3"), (2.5, "E4"), (3, "F4"), (3.5, "A4"))]
    song = {4: ((0, 3, "B4"), (3, 1, "D5")), 5: ((0, 1.5, "E5"), (1.5, 2.5, "B4")), 6: ((0, 1, "A4"), (1, 3, "B4")), 7: ((0, 3.6, "E4"),),
            10: ((0, 1, "E5"), (1, 3, "F5")), 11: ((0, 1.5, "E5"), (1.5, 1, "D5"), (2.5, 1.5, "B4")), 12: ((0, 2.5, "A4"), (2.5, 1.5, "F4")), 13: ((0, 3.6, "E4"),)}
    for bar in range(bars):
        at = bar * 4 * beat
        for k, n in riff[bar % 4]:
            if bar in (7, 15) and k > 1:
                continue
            pluck(n, at + k * beat + r.uniform(0, 0.012), 0.35 + 0.3 * (k % 1), 0.24)
        if bar in (7, 15):  # a run down the strings
            for i in range(9):
                pluck(scale[(8 - i) % 5] + str(4 + (8 - i) // 5), at + 2 * beat + i * 0.075, 0.2 + i * 0.07, 0.14, 1.2)
        for drift in (0.997, 1.003):  # a reed organ, far off
            play(tone(4 * beat + 0.8, hz("E3") * drift, decay=0.1, attack=0.9, fm=0.7, ratio=3, fm_decay=0.05), at, 0.3, 0.05)
            play(tone(4 * beat + 0.8, hz("B3" if bar % 4 < 3 else "A3") * drift, decay=0.1, attack=0.9, fm=0.5, ratio=2, fm_decay=0.05), at, 0.7, 0.045)
        for k, g, p in ((0, 0.6, 1.0), (1.5, 0.24, 1.5), (2, 0.36, 1.0), (3.5, 0.2, 1.5)) if bar % 2 == 0 else ((0, 0.6, 1.0), (2.5, 0.26, 1.5), (3, 0.3, 1.5)):
            play(tone(0.9, 104 * p, 50 * p, decay=5.5), at + k * beat, 0.5, g)
            play(noise(r, 0.05, 1500, 600, 1, decay=60), at + k * beat, 0.5, g * 0.35)
        if bar >= 8:
            for k in (1, 3):  # wood on wood
                play(tone(0.12, 1150, 1060, decay=38, attack=0.001, fm=0.8, ratio=1.5), at + k * beat, 0.8, 0.12)
        for k, length, n in song.get(bar, ()):
            play(flute(length * beat, hz(n)), at + k * beat, 0.55, 0.17)
        if bar % 8 == 0:
            play(tone(5.5, 98, decay=0.8, fm=1.8, ratio=1.41, fm_decay=0.9), at, 0.6, 0.3)
    return [reverb(left, 0.36, 0.86, 0, True), reverb(right, 0.36, 0.86, 23, True)]


def neon(_):
    """The Monkey Road, the Shibuya part: the same scale at twice the speed, with a bass and a drum machine."""
    beat = 60 / 126
    r = random.Random(22)
    roots = ["A", "A", "F", "G", "A", "A", "F", "E"] * 2
    chords = {"A": ("A", "C", "E", "G"), "F": ("F", "A", "C", "E"), "G": ("G", "B", "D", "E"), "E": ("E", "G#", "B", "D")}
    total = len(roots) * 4 * beat
    left, right = silence(total), silence(total)

    def play(sound, at, pan, gain):
        add(left, sound, at, gain * math.sqrt(1 - pan), True)
        add(right, sound, at, gain * math.sqrt(pan), True)

    def saw(length, freq, bright, decay):
        n, out, phase = int(length * SR), [], 0.0
        for i in range(n):
            t = i / SR
            phase += freq / SR
            m = bright * math.exp(-t * decay)
            env = min(1.0, t / 0.004) * min(1.0, (n - i) / (0.02 * SR))
            out.append(sum(math.sin(TAU * phase * h) / h * min(1.0, m / h) for h in range(1, 7)) * env)
        return out

    lead = [((0, 0.75, "E5"), (0.75, 0.75, "D5"), (1.5, 1, "C5"), (2.5, 0.5, "A4"), (3, 1, "C5")), ((0, 1.5, "D5"), (1.5, 0.5, "E5"), (2, 2, "A4")),
            ((0, 0.75, "C5"), (0.75, 0.75, "A4"), (1.5, 1, "C5"), (2.5, 1.5, "E5")), ((0, 1.5, "D5"), (1.5, 0.5, "G5"), (2, 2, "E5")),
            ((0, 0.75, "A5"), (0.75, 0.75, "G5"), (1.5, 1, "E5"), (2.5, 0.5, "D5"), (3, 1, "E5")), ((0, 1.5, "C5"), (1.5, 0.5, "D5"), (2, 2, "E5")),
            ((0, 1, "F5"), (1, 1, "E5"), (2, 1, "C5"), (3, 1, "A4")), ((0, 1, "B4"), (1, 1, "D5"), (2, 2, "E5"))]
    for bar, root in enumerate(roots):
        at, second = bar * 4 * beat, bar >= 8
        for k in range(4):
            play(tone(0.32, 150, 46, decay=11), at + k * beat, 0.5, 0.62)
            play(noise(r, 0.02, 3000, 1500, 1, decay=120), at + k * beat, 0.5, 0.2)
            play(noise(r, 0.1, 6200, 5200, 2.0, "high", decay=34), at + (k + 0.5) * beat, 0.62, 0.13)
            if k % 2:
                play(noise(r, 0.22, 1900, 1300, 0.9, decay=17), at + k * beat, 0.48, 0.3)
        if second:
            for k in range(16):
                play(noise(r, 0.04, 6800, 6000, 2.0, "high", decay=80), at + k * beat / 4, 0.3, 0.05)
        for k in range(8):  # octaves on the bass
            play(saw(beat * 0.42, hz(root + "2") * (0.5 if k % 2 == 0 else 1.0), 2.6, 9), at + k * beat / 2, 0.5, 0.3)
        for k in (0.75, 1.5, 2.75, 3.5) if bar % 2 else (0, 1.5, 2.5):
            for i, n in enumerate(chords[root]):
                play(saw(0.3, hz(n + "4") * (1 + 0.004 * (i % 2)), 1.6, 9), at + k * beat, 0.2 + 0.2 * i, 0.06)
        for k in range(8):  # a game machine somewhere
            n = chords[root][(k * 3 + bar) % 4]
            play(tone(0.12, hz(n + "6"), decay=16, attack=0.002, fm=0.9, ratio=2), at + (k + 0.25) * beat / 2, 0.85 if k % 2 else 0.15, 0.045)
        if second:
            for k, length, n in lead[bar % 8]:
                for drift, pan in ((0.996, 0.35), (1.004, 0.65)):
                    play(saw(length * beat * 0.92, hz(n) * drift, 2.4, 1.2), at + k * beat, pan, 0.1)
        elif bar % 4 == 3:
            for i in range(6):
                play(tone(0.5, hz(("E", "D", "C", "A", "G", "E")[i] + "5"), decay=7, fm=2.4, ratio=2, fm_decay=10), at + (2 + i / 3) * beat, 0.3 + i * 0.08, 0.13)
    return [reverb(left, 0.2, 0.76, 0, True), reverb(right, 0.2, 0.76, 23, True)]


def tavern(_):
    """A jig for people who should have gone home: squeezebox, fiddle, a stamping foot and spoons. In A minor, 6/8."""
    beat = 60 / 112  # a dotted quarter; an eighth is a third of it
    e = beat / 3
    r = random.Random(41)
    chords = {"Am": ("A", "C", "E"), "G": ("G", "B", "D"), "F": ("F", "A", "C"), "E": ("E", "G#", "B"), "C": ("C", "E", "G"), "Dm": ("D", "F", "A")}
    bars = "Am Am G G Am F E Am  C G Am E F C E Am".split() * 2
    one = ["A4 C5 E5 A5 E5 C5", "B4 C5 D5 E5 - C5", "G4 B4 D5 G5 D5 B4", "A4 B4 C5 D5 - B4", "A4 C5 E5 A5 - G5", "F5 E5 D5 C5 - A4", "B4 G#4 B4 E5 D5 B4", "A4 - - A4 - -",
           "E5 - G5 G5 E5 C5", "D5 - G5 G5 D5 B4", "C5 E5 A5 A5 G5 E5", "E5 - D5 B4 - -", "A5 - F5 C5 F5 A5", "G5 E5 C5 E5 G5 -", "G#5 E5 B4 D5 C5 B4", "A4 - E4 A4 - -"]
    total = len(bars) * 2 * beat
    left, right = silence(total), silence(total)

    def play(sound, at, pan, gain):
        at %= total
        add(left, sound, at, gain * math.sqrt(1 - pan), True)
        add(right, sound, at, gain * math.sqrt(pan), True)

    def squeeze(length, freq):  # two reeds that disagree
        n, out, a, b = int(length * SR), [], 0.0, 0.0
        for i in range(n):
            t = i / SR
            a += freq / SR
            b += freq * 1.009 / SR
            env = min(1.0, t / 0.02) * min(1.0, (n - i) / (0.04 * SR)) * (0.85 + 0.15 * math.exp(-t * 6))
            out.append(sum(math.sin(TAU * h * a) / h + math.sin(TAU * h * b) / h for h in (1, 2, 3, 5)) * env * 0.4)
        return out

    def fiddle(length, freq):
        n, out, a, low = int(length * SR), [], 0.0, 0.0
        for i in range(n):
            t = i / SR
            a += freq * (1 + 0.006 * min(1.0, t * 4) * math.sin(TAU * 5.7 * t) - 0.03 * math.exp(-t * 35)) / SR
            saw = 2 * (a % 1.0) - 1
            low += 0.42 * (saw + 0.12 * r.uniform(-1, 1) - low)
            out.append(low * min(1.0, t / 0.03) * min(1.0, (n - i) / (0.03 * SR)))
        return out

    for bar, chord in enumerate(bars):
        at = bar * 2 * beat
        a, b, c = chords[chord]
        second = bar >= 16
        for k, n in ((0, a), (1, c if bar % 2 == 0 else a)):  # somebody's boot, and a bass with two strings
            play(tone(0.5, hz(n + "2"), decay=6, fm=1.6, ratio=1, fm_decay=12), at + k * beat, 0.45, 0.42)
            play(tone(0.18, 95, 55, decay=20), at + k * beat, 0.5, 0.5 if k == 0 else 0.35)
            play(noise(r, 0.05, 500, 200, 1, "low", decay=50), at + k * beat, 0.5, 0.5)
        for k in (0, 1):  # um-pa-pa
            for j in (1, 2):
                for n, pan in ((b, 0.25), (c, 0.35)):
                    play(squeeze(e * 0.62, hz(n + "3")), at + k * beat + j * e, pan, 0.075 if j == 1 else 0.055)
        for k in range(6):  # spoons
            if k in (0, 2, 3, 5) or bar % 4 == 3:
                play(tone(0.05, 2300, 2100, decay=70, attack=0.001, fm=1.5, ratio=1.6), at + k * e + r.uniform(0, 0.008), 0.8, 0.1 if k % 3 == 0 else 0.055)
        if bar % 2:
            play(noise(r, 0.16, 3600, 2500, 2, decay=24), at + beat, 0.62, 0.12)  # hands
        notes = one[bar % 16].split()
        for k, n in enumerate(notes):
            if n == "-":
                continue
            long = 1
            while k + long < 6 and notes[k + long] == "-":
                long += 1
            when = at + k * e + r.uniform(0, 0.012)
            if second:
                play(fiddle(long * e * 0.96, hz(n)), when, 0.68, 0.2)
                if bar % 4 < 2:
                    play(squeeze(long * e * 0.9, hz(n) / 2), when, 0.3, 0.07)
            else:
                play(squeeze(long * e * 0.92, hz(n)), when, 0.4, 0.115)
    return [reverb(left, 0.16, 0.7, 0, True), reverb(right, 0.16, 0.7, 23, True)]


SOUNDS = {f.__name__: (f, p) for f, p in (
    (voyage, .7), (clink, .4), (card, .35), (dice, .6), (mole, .6), (cluck, .45), (squawk, .6), (snore, .5), (scrub, .3), (reel, .4), (plop, .5), (leviathan, .85), (surf, .5), (tavern, .6),
    (horn, .6), (pachin, .45), (tumble, .85), (groan, .9),
    (cast_fireball, .7), (hit_fireball, .9), (cast_ice, .55), (hit_ice, .7), (lightning, .9), (shield, .6),
    (heal, .6), (hotfoot, .65), (cheer, .7), (blink, .65), (ready, .45), (critical, .55), (cast_spark, .5), (hit_spark, .55), (fire_ring, .75), (ice_wall, .75),
    (skate, .5), (pickup, .6), (cast_boulder, .7), (hit_boulder, .9), (stone_skin, .7), (quake, .9),
    (cast_air_slash, .55), (hit_air_slash, .7), (whirlwind, .6), (rune_shield, .55), (leap, .6), (hop, .5), (clash, .75), (void, .8), (page, .4), (scratch, .3), (cast_soul_drain, .6),
    (hit_soul_drain, .65), (cloak, .55), (cast_bloodthorn, .7), (hit_bloodthorn, .75), (briar, .5), (snapjaw, .55), (snap, .8), (swap, .6), (coin, .5), (gunshot, .9), (ricochet, .5), (boom, .9), (throw, .45), (drink, .6), (slap, .85), (croak, .5), (hoot, .45), (boing, .55), (chime, .45), (shriek, .55), (purr, .6), (toll, .75), (heart, .8), (stomp, .85), (spur, .5), (grunt, .85), (rattle, .65), (whisper, .7), (moan, .7), (howl, .75), (snarl, .8), (lion, .95), (cackle, .55), (squeak, .5), (clank, .7), (gong, .8), (rooster, .6), (boil, .65), (splash, .55), (pluck, .55), (smash, .65), (brew, .55), (potion, .6), (portal, .6), (deflect, .6), (critical_hit, .85), (fizzle, .5), (hurt, .8), (blocked, .55), (round_start, .7),
    (win, .65), (lose, .65), (draw_loop, .35), (ambience, .5), (music, .6), (showdown, .6), (gladiators, .62), (shrine, .6), (neon, .6), (clunk, .6), (taiko, .85), (oni, .85), (meow, .75), (yip, .6), (coo, .5), (baa, .5), (gull, .4), (flap, .55))}
for n in (1, 2, 3):
    SOUNDS["step%d" % n] = (step, .5)


def make(name):
    fn, peak = SOUNDS[name]
    result = fn(random.Random(name))
    save(name, result if isinstance(result[0], list) else [result], peak)
    return name


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    names = sys.argv[1:] or list(SOUNDS)
    with Pool(min(6, os.cpu_count() or 1)) as pool:
        print("made", ", ".join(pool.imap_unordered(make, names)))
