#!/usr/bin/env python3
"""The music of Hexenkiez: dark peak-time techno, 138 beats a minute, from scratch (standard library only).
Run: python3 tools/make_techno.py   It takes about a minute.

Bars 0-7    kick, rumble and hats
     8-23   the acid line comes in with its filter shut, and opens very slowly
     24-31  the kick is gone; everything winds up
     32-47  the drop, with a second acid line from bar 40"""
import array, math, random
from multiprocessing import Pool
import make_audio as studio

SR = studio.SR = 32000  # finer than the other sounds, for the sake of the hats
STEP = round(SR * 60 / 138 / 4)  # samples in a sixteenth
BAR = STEP * 16
BARS = 48
TOTAL = BAR * BARS
BREAK, DROP = 24, 32
ROOT = 31  # G1, as a midi note
TAU = math.tau


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def blank():
    return array.array("f", bytes(4 * TOTAL))


def put(bus, sound, at, gain=1.0):
    """At a sample; what runs past the end comes in again at the start."""
    for i, v in enumerate(sound):
        bus[(at + i) % TOTAL] += v * gain


def pan(buses, sound, at, where, gain):
    put(buses[0], sound, at, gain * math.sqrt(1 - where))
    put(buses[1], sound, at, gain * math.sqrt(where))


def highpass(sound, cut, poles=1):
    k = math.exp(-TAU * cut / SR)
    for _ in range(poles):
        out, y, last = [], 0.0, 0.0
        for v in sound:
            y = k * (y + v - last)
            last = v
            out.append(y)
        sound = out
    return sound


def lowpass(sound, cut, poles=1):
    k = 1 - math.exp(-TAU * cut / SR)
    for _ in range(poles):
        out, y = [], 0.0
        for v in sound:
            y += k * (v - y)
            out.append(y)
        sound = out
    return sound


def full(sound):
    """As loud as it goes; the filters take a lot away."""
    top = max(map(abs, sound))
    return [v / top for v in sound]


def hiss(r, seconds, decay, cut, poles=2, attack=0.0005):
    n = int(seconds * SR)
    raw = highpass([r.uniform(-1, 1) for _ in range(n)], cut, poles)
    return [v * min(1.0, i / SR / attack) * math.exp(-i / SR / decay) * min(1.0, (n - i) / 200) for i, v in enumerate(raw)]


def hall(buses, wet, feedback=0.84):
    return [studio.reverb(buses[side], wet, feedback, 29 * side, True) for side in (0, 1)]


def kicked(bar):
    """The steps of a bar with a kick on them."""
    if BREAK <= bar < DROP:
        return ()
    if bar % 16 == 15 and bar < BREAK or bar == 39:
        return (0, 4, 8, 12, 14)
    if bar == BREAK - 1:
        return (0, 4, 8)
    if bar == BARS - 1:
        return (0, 4, 8, 11, 14)
    return (0, 4, 8, 12)


# --- One function per group of machines. Each returns left and right. ---

def nine_o_nine(drive_):
    """A sine that falls out of the sky, a click in front, and an overdriven desk behind it."""
    r = random.Random(1)
    out, phase = [], 0.0
    n = int(0.40 * SR)
    for i in range(n):
        t = i / SR
        phase += (hz(ROOT) + 250 * math.exp(-t / 0.010) + 52 * math.exp(-t / 0.045)) / SR
        body = math.sin(TAU * phase) * min(1.0, t / 0.0006) * (1.0 if t < 0.07 else math.exp(-(t - 0.07) / 0.085))
        click = r.uniform(-1, 1) * math.exp(-t / 0.0035) * 0.55
        out.append((math.tanh(drive_ * (body + click) + 0.18) - math.tanh(0.18)) * min(1.0, (n - i) / 400))
    return highpass(out, 24)


def drums(_):
    bus = blank()
    plain, heavy = nine_o_nine(2.8), nine_o_nine(5.0)
    for bar in range(BARS):
        for step in kicked(bar):
            put(bus, heavy if bar >= DROP else plain, bar * BAR + step * STEP, 0.95 if step % 4 == 0 else 0.7)
    # Before the drop a kick can be heard through the wall, and comes closer
    for bar in range(28, 31):
        muffled = lowpass(plain, 60 + 45 * (bar - 28), 2)
        for beat in range(4):
            put(bus, muffled, bar * BAR + beat * 4 * STEP, 0.5)
    return bus, bus


def rumble(_):
    """The sub rolls in the gaps between the kicks, like a train under the floor."""
    r = random.Random(2)
    out, phase, low, lower = blank(), 0.0, 0.0, 0.0
    k = 1 - math.exp(-TAU * 105 / SR)
    swell = (0.0, 0.72, 0.86, 1.0)
    for bar in range(BARS):
        if BREAK <= bar < DROP:
            continue
        for step in range(16):
            note = ROOT + (1 if bar % 8 == 7 and step >= 8 else 0)
            loud = swell[step % 4] * (1.0 if bar >= DROP else 0.85)
            at = bar * BAR + step * STEP
            for i in range(STEP):
                phase += hz(note) / SR
                low += k * (r.uniform(-1, 1) - low)
                lower += k * (low - lower)
                shape = min(1.0, i / 260) * min(1.0, (STEP - i) / 500) * (1 - 0.35 * i / STEP)
                out[at + i] = math.tanh(1.9 * (math.sin(TAU * phase) + 0.25 * math.sin(2 * TAU * phase) + 3.4 * lower)) * loud * shape * 0.62
    return out, out


def hats(_):
    r = random.Random(3)
    left_right = [blank(), blank()]
    closed = [full(hiss(r, 0.07, 0.013 + 0.003 * k, 7600, 3)) for k in range(5)]
    opened = [full(hiss(r, 0.2, 0.062, 6400, 3)) for _ in range(3)]
    bell = []
    for i in range(int(0.3 * SR)):  # a ride: a handful of clashing square waves
        t = i / SR
        bell.append(sum(1 if (t * f) % 1 < 0.5 else -1 for f in (2610, 3170, 3930, 4490, 5270, 6110)) / 6)
    bell = [(a * 0.5 + b) * math.exp(-i / SR / 0.075) for i, (a, b) in enumerate(zip(highpass(bell, 5200, 3), hiss(r, 0.3, 0.09, 6200, 2)))]
    bell = full(bell)
    for bar in range(BARS):
        quiet = BREAK <= bar < DROP
        for step in range(16):
            at = bar * BAR + step * STEP + (90 if step % 2 else 0)  # a hair of swing
            if (bar >= 2 and not quiet) or (quiet and bar >= 28 and bar < 31):
                level = (0.42, 0.62, 0.0 if bar >= 4 else 0.5, 0.7)[step % 4] * (0.5 if quiet else 1.0)
                pan(left_right, closed[r.randrange(5)], at, 0.42 + 0.16 * (step % 2), level * r.uniform(0.85, 1.0))
            if bar >= 4 and not quiet and step % 4 == 2:
                pan(left_right, opened[r.randrange(3)], at, 0.5, 0.95)
            if (16 <= bar < BREAK or bar >= DROP) and step % 2 == 0:
                pan(left_right, bell, at, 0.62, (0.62 if step % 4 == 0 else 0.4) * (1.0 if bar >= DROP else 0.6))
    return left_right


def metal(_):
    """Pipes, plates and an oil drum, in patterns that do not fit the bar, so they keep shifting."""
    r = random.Random(4)
    left_right = [blank(), blank()]

    def struck(base, parts, decay, dirt, seconds):
        out = []
        for i in range(int(seconds * SR)):
            t = i / SR
            v = sum(math.sin(TAU * base * p * t + 1.5 * math.sin(TAU * base * 1.41 * t) * math.exp(-t / 0.02)) * math.exp(-t / (decay / (1 + 0.4 * k))) for k, p in enumerate(parts))
            out.append(math.tanh(dirt * (v / 2.2 + r.uniform(-1, 1) * 0.8 * math.exp(-t / 0.004))))
        return highpass(out, 160)

    pipe = struck(612, (1, 1.47, 2.09, 2.56, 3.39), 0.06, 2.5, 0.25)
    plate = struck(1130, (1, 1.34, 1.83, 2.71, 3.17), 0.035, 3.5, 0.18)
    drum = struck(148, (1, 1.59, 2.14, 2.65, 3.6), 0.13, 3.0, 0.45)
    burst = []
    raw = hiss(r, 0.26, 0.055, 900, 2)
    for i, v in enumerate(lowpass(raw, 5200)):
        t = i / SR
        burst.append(math.tanh(3 * v * (1.0 if t > 0.03 else 0.35 + 0.65 * ((t * 100) % 1 < 0.35))))
    for bar in range(BARS):
        quiet = BREAK <= bar < DROP
        for step in range(16):
            at, count = bar * BAR + step * STEP, bar * 16 + step
            if bar >= 4 and not quiet and count % 32 % 7 == 3:
                pan(left_right, pipe, at, 0.25, 0.30)
            if bar >= 8 and not quiet and count % 5 == 1:
                pan(left_right, plate, at, 0.78, 0.17 if bar < DROP else 0.24)
            if count % 64 in (22, 47, 54) and not quiet or quiet and count % 64 == 32:
                pan(left_right, drum, at, 0.4, 0.42)
            if bar >= 12 and not quiet and step % 8 == 4:
                pan(left_right, burst, at, 0.5, 0.42 if bar < DROP else 0.55)
    # The roll: it speeds up and gets louder until it falls off the edge
    rolls = [28 * 16 + s for s in range(0, 32, 4)] + [30 * 16 + s for s in range(0, 16, 2)] + [31 * 16 + s / 2 for s in range(0, 24)]
    for s in rolls:
        near = (s / 16 - 28) / 4
        pan(left_right, burst, int(s * STEP), 0.5, 0.06 + 0.5 * near ** 2)
    return hall(left_right, 0.22)


BITE, GAIN = 0.35, 5.5  # a quiet saw leaves the filter room to whistle


def three_o_three(pattern, bars, mouth, squelch, seed):
    """A saw through a ladder filter that is close to screaming. mouth(bar) is how far it is open, 0 to 1.
    The pattern has a (note above the root, accent, slide) for each step, or None."""
    out = blank()
    s1 = s2 = s3 = s4 = phase = amp = punch = 0.0
    freq = target = hz(ROOT + 12)
    for bar in range(*bars):
        for step in range(16):
            hit = pattern[(step + 16 * ((bar - bars[0]) % (len(pattern) // 16)))]
            at = bar * BAR + step * STEP
            before = pattern[(step - 1) % 16]
            tied = hit is not None and before is not None and before[2]
            wide = mouth(bar + step / 16)
            if hit:
                target = hz(ROOT + 12 + hit[0])
                accent = hit[1]
                if not tied:
                    freq, punch, amp = target, 1.0, 0.0
            falls = math.exp(-1 / SR / ((0.05 if hit and hit[1] else 0.10) + 0.07 * wide))
            base = 110 * 2 ** (3.4 * wide)
            lift = (2.4 + 2.2 * wide) * (1.7 if hit and hit[1] else 1.0)
            gate = STEP if hit and hit[2] else int(STEP * 0.62)
            for i in range(STEP):
                freq += (target - freq) * 0.0022
                move = freq / SR
                phase += move
                if phase >= 1:
                    phase -= 1
                saw = 2 * phase - 1
                if phase < move:  # round the corner off, or it whistles
                    x = phase / move
                    saw -= x + x - x * x - 1
                elif phase > 1 - move:
                    x = (phase - 1) / move
                    saw -= x * x + x + x + 1
                punch *= falls
                open_ = hit is not None and i < gate
                amp += ((1.0 if open_ else 0.0) - amp) * (0.02 if open_ else 0.004)
                cut = min(base * (1 + lift * punch), 6800)
                k = 1 - math.exp(-TAU * cut / SR)
                s1 += k * (math.tanh(BITE * saw - squelch * s4) - s1)
                s2 += k * (s1 - s2)
                s3 += k * (s2 - s3)
                s4 += k * (s3 - s4)
                out[at + i] = math.tanh(GAIN * (1 + 1.8 * wide) * s4 * amp * (1.35 if hit and hit[1] else 0.85))
    return highpass(out, 130)


A, S = True, True
_, __ = False, False
FIRST = [(0, _, _), (0, _, _), (12, A, _), None, (0, _, S), (3, _, _), (0, A, _), None,
         (1, _, _), (0, _, _), None, (12, A, S), (10, _, _), (0, _, _), (6, A, S), (0, _, _)]
SECOND = [(24, A, S), (12, _, _), None, (15, _, _), (13, A, _), None, (12, _, S), (18, A, S),
          (12, _, _), None, (22, A, _), (12, _, _), None, (13, _, S), (24, A, _), None]


def echoes(line, where, much):
    """The line itself, and three repeats a dotted eighth apart that hop from side to side."""
    buses = [blank(), blank()]
    for side, share in ((0, 1 - where), (1, where)):
        gain = math.sqrt(share)
        for i, v in enumerate(line):
            buses[side][i] += v * gain
    for n in range(1, 4):
        side, late, gain = n % 2, n * 3 * STEP, much * 0.55 ** (n - 1)
        bus = buses[side]
        for i in range(TOTAL):
            bus[i] += line[i - late] * gain
    return buses


def acid(_):
    def mouth(bar):
        if bar < BREAK:
            return 0.04 + 0.56 * ((bar - 8) / 16) ** 1.4  # so slowly that you hardly notice
        if bar < DROP:
            return 0.10 + 0.85 * ((bar - BREAK) / 8) ** 2
        return 0.72 + 0.2 * math.sin(TAU * (bar - DROP) / 8)
    line = three_o_three(FIRST, (8, BARS), mouth, 4.6, 5)
    for i in range((DROP * 16 - 4) * STEP, DROP * BAR):  # it holds its breath
        line[i] *= max(0.0, 1 - (i - (DROP * 16 - 4) * STEP) / 300)
    for i in range(BREAK * BAR, DROP * BAR):
        line[i] *= 0.62 + 0.3 * (i / BAR - BREAK) / 8
    return echoes(line, 0.42, 0.26)


def acid_two(_):
    line = three_o_three(SECOND, (40, BARS), lambda bar: 0.35 + 0.5 * (bar - 40) / 8, 4.7, 6)
    return echoes([v * 0.62 for v in line], 0.62, 0.3)


def warehouse(_):
    """Drone, draught, a chord somewhere at the back of the hall, and what builds up before the drop."""
    r = random.Random(7)
    left_right = [blank(), blank()]
    for side in (0, 1):
        bus = left_right[side]
        phases = [r.random() for _ in range(5)]
        speeds = [hz(ROOT + n) * d / SR for n, d in ((0, 0.997), (0, 1.004), (7, 1.0 + 0.002 * side), (12, 0.995), (13, 1.001))]
        y = z = w1 = w2 = 0.0
        for i in range(TOTAL):
            bar = i / BAR
            v = 0.0
            for k in range(5):
                phases[k] = (phases[k] + speeds[k]) % 1.0
                v += phases[k] - 0.5
            if i % 64 == 0:
                deep = max(0.0, min(1.0, (bar - BREAK) * 2)) * (1.0 if bar < DROP - 0.25 else 0.0)
                turn = 0.5 + 0.5 * math.sin(TAU * (bar / 6 + 0.25 * side))
                k1 = 1 - math.exp(-TAU * (130 + 160 * turn + 700 * deep * max(0.0, (bar - BREAK) / 8) ** 2) / SR)
                k2 = 1 - math.exp(-TAU * (420 + 500 * turn) / SR)
                loud = 0.10 + 0.30 * deep
            y += k1 * (v - y)
            z += k1 * (y - z)
            n = r.uniform(-1, 1)
            w1 += k2 * (n - w1)
            w2 += 0.02 * (w1 - w2)
            bus[i] = z * loud + (w1 - w2) * loud * 0.35
    # The chord: hypnotic, always in the same place, always further off than you think
    chord, y1, y2 = [], 0.0, 0.0
    tones = [hz(ROOT + n) for n in (24, 27, 31, 34)]
    for i in range(int(0.5 * SR)):
        t = i / SR
        v = sum((t * f * d) % 1.0 - 0.5 for f in tones for d in (0.996, 1.005)) / 4
        k = 1 - math.exp(-TAU * (260 + 2300 * math.exp(-t / 0.05)) / SR)
        y1 += k * (v - y1)
        y2 += k * (y1 - y2)
        chord.append(y2 * math.exp(-t / 0.12))
    for bar in range(8, BARS):
        for step in ((6,) if bar % 2 == 0 else (3, 14)):
            for echo in range(4):
                pan(left_right, chord, bar * BAR + (step + echo * 3) * STEP, 0.2 + 0.6 * (echo % 2), (0.6 if bar < DROP else 0.42) * 0.55 ** echo)
    left_right = hall(left_right, 0.42, 0.88)
    # The wind-up: noise and a tone that both climb for four bars, then nothing for a beat
    start, stop = 27 * BAR, (DROP * 16 - 4) * STEP
    y = w = phase = 0.0
    for i in range(start, stop):
        x = (i - start) / (stop - start)
        k = 1 - math.exp(-TAU * (300 * 24 ** x) / SR)
        n = r.uniform(-1, 1)
        y += k * (n - y)
        w += 0.35 * k * (y - w)
        phase += hz(ROOT + 24) * 2 ** (2 * x) / SR
        v = (y - w) * 0.75 * x ** 1.6 + math.tanh(2 * math.sin(TAU * phase + 1.6 * math.sin(TAU * phase * 1.5))) * 0.13 * x ** 2
        left_right[0][i] += v * (0.8 + 0.2 * math.sin(x * 60))
        left_right[1][i] += v * (0.8 - 0.2 * math.sin(x * 60))
    for i in range(stop, DROP * BAR):
        for side in (0, 1):
            left_right[side][i] *= max(0.0, 1 - (i - stop) / 1500)
    # And the ceiling comes down
    for bar, size in ((DROP, 1.0), (40, 0.5), (0, 0.4), (BREAK, 0.7)):
        for side in (0, 1):
            crash = hiss(r, 3.2, 0.75, 3000, 1)
            put(left_right[side], crash, bar * BAR, 0.42 * size)
        phase, boom = 0.0, []
        for i in range(int(2.4 * SR)):
            t = i / SR
            phase += (30 + 60 * math.exp(-t / 0.12)) / SR
            boom.append(math.tanh(2.5 * math.sin(TAU * phase)) * math.exp(-t / 0.7) * min(1.0, (2.4 - t) / 0.1))
        for side in (0, 1):
            put(left_right[side], boom, bar * BAR, 0.5 * size)
    return left_right


# --- The mixing desk: (group, how loud, how far it ducks under the kick) ---

DESK = ((drums, 0.66, 0.0), (rumble, 0.52, 0.9), (hats, 0.50, 0.25), (metal, 0.95, 0.3), (acid, 0.52, 0.4), (acid_two, 0.46, 0.4), (warehouse, 0.72, 0.75))


def _run(k):
    return [array.array("f", side) for side in DESK[k][0](None)]


def main():
    with Pool(6) as pool:
        groups = pool.map(_run, range(len(DESK)), 1)
    ducked = array.array("f", bytes(4 * TOTAL))  # 1 right on a kick, 0 when it has gone
    back = int(STEP * 2.7)
    for bar in range(BARS):
        for step in kicked(bar):
            at = bar * BAR + step * STEP
            for i in range(back):
                j = (at + i) % TOTAL
                ducked[j] = max(ducked[j], (1 - i / back) ** 1.3)
    mix = []
    for side in (0, 1):
        out = array.array("f", bytes(4 * TOTAL))
        for (group, loud, under), sound in zip(DESK, groups):
            line = sound[side]
            for i in range(TOTAL):
                out[i] += line[i] * loud * (1 - under * ducked[i])
        for i in range(TOTAL):  # a little less before the drop, so there is somewhere to go
            out[i] = math.tanh(out[i] * (1.0 if i >= DROP * BAR else 0.8))
        mix.append(out)
    studio.save("techno", mix, 0.5)
    print("made techno: %.1f s at %.1f bpm" % (TOTAL / SR, SR * 60 / STEP / 4))


if __name__ == "__main__":
    main()
