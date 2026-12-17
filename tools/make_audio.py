"""Generates every sound effect and music loop in Thistlewake.

Run:  python3 tools/make_audio.py
Writes assets/audio/<name>.pcm  (raw 16-bit signed little-endian, mono, 22050 Hz).
The game loads these at start (scripts/autoload/sfx.gd). Everything here is
synthesised from scratch, so there are no licences to worry about.
Needs numpy and scipy.
"""
import os
import numpy as np
from scipy.signal import butter, lfilter

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rng = np.random.default_rng(7)


# ------------------------------------------------------------------ building blocks
def t_of(sec):
    return np.arange(int(sec * SR)) / SR


def midi(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def phase(freq):
    """freq: float or per-sample array -> running phase in radians."""
    f = np.broadcast_to(np.asarray(freq, dtype=float), np.shape(freq) if np.ndim(freq) else (1,))
    return 2 * np.pi * np.cumsum(f) / SR


def sine(freq, n):
    return np.sin(phase(np.full(n, freq) if np.isscalar(freq) else freq))


def pulse(freq, n, duty=0.25):
    """Band-limited pulse wave built from harmonics, so it's bright but not harsh."""
    f = np.full(n, freq) if np.isscalar(freq) else freq
    ph = phase(f)
    out = np.zeros(n)
    top = float(np.max(f))
    k = 1
    while k * top < SR / 2.6 and k <= 24:
        out += (np.sin(np.pi * k * duty) / k) * np.cos(k * ph)
        k += 1
    return out / max(1e-9, np.max(np.abs(out)))


def tri(freq, n):
    f = np.full(n, freq) if np.isscalar(freq) else freq
    ph = phase(f)
    out = np.zeros(n)
    top = float(np.max(f))
    for k in range(1, 16, 2):
        if k * top > SR / 2.6:
            break
        out += ((-1) ** ((k - 1) // 2)) * np.sin(k * ph) / (k * k)
    return out / max(1e-9, np.max(np.abs(out)))


def noise(n):
    return rng.uniform(-1, 1, n)


def lowpass(x, hz, order=2):
    b, a = butter(order, min(0.99, hz / (SR / 2)), btype="low")
    return lfilter(b, a, x)


def highpass(x, hz, order=2):
    b, a = butter(order, min(0.99, hz / (SR / 2)), btype="high")
    return lfilter(b, a, x)


def env_exp(n, decay):
    return np.exp(-np.arange(n) / SR / decay)


def env_adsr(n, a=0.005, d=0.08, s=0.6, r=0.05):
    e = np.ones(n) * s
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = max(1, min(na, n)); e[:na] = np.linspace(0, 1, na)
    nd = max(0, min(nd, n - na)); e[na:na + nd] = np.linspace(1, s, nd) if nd else e[na:na + nd]
    nr = max(1, min(nr, n)); e[-nr:] *= np.linspace(1, 0, nr)
    return e


def sweep(f0, f1, n, curve=1.0):
    x = np.linspace(0, 1, n) ** curve
    return f0 * (f1 / f0) ** x


def fade(x, ms_in=2, ms_out=8):
    x = x.copy()
    a, b = int(ms_in * SR / 1000), int(ms_out * SR / 1000)
    if a: x[:a] *= np.linspace(0, 1, a)
    if b: x[-b:] *= np.linspace(1, 0, b)
    return x


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def seq(notes, step, fn):
    """Play notes one after another: notes = list of midi numbers, step seconds each."""
    out = np.zeros(int(step * SR * len(notes)) + int(0.4 * SR))
    for i, m in enumerate(notes):
        s = fn(m)
        a = int(i * step * SR)
        out[a:a + len(s)] += s[:len(out) - a]
    return out


def save(name, x, peak=0.8, trim=True):
    x = np.asarray(x, dtype=float)
    if trim:  # drop the silent tail left over by note padding
        loud = np.nonzero(np.abs(x) > 1e-3 * max(1e-9, np.max(np.abs(x))))[0]
        if len(loud):
            x = fade(x[:loud[-1] + 1], 0, 4)
    m = np.max(np.abs(x))
    if m > 0:
        x = x / m * peak
    pcm = np.clip(np.round(x * 32767), -32768, 32767).astype("<i2")
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, name + ".pcm"), "wb") as f:
        f.write(pcm.tobytes())
    return len(pcm) / SR


# ------------------------------------------------------------------ sound effects
def sfx():
    out = {}
    # Hitting a monster: a soft thump plus a short filtered crack.
    n = int(0.13 * SR)
    thump = sine(sweep(190, 70, n, 0.6), n) * env_exp(n, 0.045)
    crack = lowpass(noise(n), 3200) * env_exp(n, 0.018)
    out["hit"] = (fade(mix(thump * 0.9, crack * 0.7)), 0.6)
    # Critical: the same, plus a bright little ting.
    n2 = int(0.22 * SR)
    ting = pulse(1318.5, n2, 0.3) * env_exp(n2, 0.06) * 0.35 + sine(1975.5, n2) * env_exp(n2, 0.05) * 0.25
    out["crit"] = (fade(mix(thump, crack * 0.8, ting)), 0.7)
    # Player gets hurt: a low buzzy drop.
    n = int(0.18 * SR)
    out["hurt"] = (fade(pulse(sweep(260, 130, n), n, 0.4) * env_exp(n, 0.07) + lowpass(noise(n), 1500) * env_exp(n, 0.03) * 0.4), 0.55)
    # Monster defeated: a bubbly pop that rises.
    n = int(0.16 * SR)
    pop = sine(sweep(320, 980, n, 0.7), n) * env_exp(n, 0.05)
    puff = lowpass(noise(n), 2200) * env_exp(n, 0.04) * 0.4
    out["pop"] = (fade(mix(pop, puff)), 0.6)
    # Dodge roll: a filtered whoosh.
    n = int(0.22 * SR)
    shape = np.sin(np.linspace(0, np.pi, n)) ** 1.5
    w = lowpass(noise(n), 1800) * shape
    out["dodge"] = (fade(w), 0.45)
    # Melee skill swing: shorter, brighter whoosh.
    n = int(0.14 * SR)
    shape = np.sin(np.linspace(0, np.pi, n)) ** 2
    out["swing"] = (fade(highpass(lowpass(noise(n), 4200), 500) * shape), 0.4)
    # Spell: a quick sparkly arpeggio.
    def blip(m):
        k = int(0.11 * SR)
        return sine(midi(m), k) * env_exp(k, 0.05) + pulse(midi(m), k, 0.5) * env_exp(k, 0.03) * 0.2
    out["magic"] = (fade(seq([81, 86, 91], 0.045, blip)), 0.45)
    # Bow: a plucked string (Karplus-Strong) with a small snap.
    n = int(0.25 * SR)
    period = int(SR / 196)
    buf = noise(period)
    ks = np.zeros(n)
    for i in range(n):
        ks[i] = buf[i % period]
        buf[i % period] = 0.5 * (buf[i % period] + buf[(i + 1) % period]) * 0.994
    snap = highpass(noise(n), 2000) * env_exp(n, 0.008) * 0.5
    out["bow"] = (fade(mix(ks * 0.8, snap)), 0.5)
    # Heal: a warm swelling chord.
    n = int(0.6 * SR)
    sw = np.sin(np.linspace(0, np.pi, n)) ** 0.8
    chord = sum(sine(midi(m), n) for m in [72, 76, 79, 84]) / 4
    shimmer = sine(midi(96), n) * 0.15 * (0.5 + 0.5 * np.sin(np.arange(n) / SR * 2 * np.pi * 7))
    out["heal"] = (fade((chord + shimmer) * sw), 0.5)
    # Level up: rising arpeggio and a held chord.
    def note(m, length=0.11):
        k = int(length * SR)
        return (pulse(midi(m), k, 0.25) * 0.5 + tri(midi(m), k) * 0.5) * env_adsr(k, 0.004, 0.05, 0.7, 0.03)
    arp = seq([72, 76, 79, 84], 0.085, note)
    k = int(0.55 * SR)
    held = sum(tri(midi(m), k) for m in [72, 76, 79, 84]) / 4 * env_exp(k, 0.25)
    lv = np.zeros(len(arp) + k)
    lv[:len(arp)] += arp
    lv[int(4 * 0.085 * SR):int(4 * 0.085 * SR) + k] += held * 0.9
    out["levelup"] = (fade(lv), 0.6)
    # Potion: two little gulps and a sparkle.
    def gulp(m):
        k = int(0.09 * SR)
        return sine(sweep(midi(m), midi(m) * 0.7, k), k) * env_exp(k, 0.035)
    g = seq([67, 64], 0.1, gulp)
    k = int(0.25 * SR)
    sparkle = sine(midi(91), k) * env_exp(k, 0.07) * 0.4
    out["potion"] = (fade(mix(g, np.concatenate([np.zeros(int(0.2 * SR)), sparkle]))), 0.5)
    # Coins: two quick bright tones.
    def coin(m):
        k = int(0.12 * SR)
        return pulse(midi(m), k, 0.5) * env_exp(k, 0.06)
    out["coin"] = (fade(seq([83, 88], 0.06, coin)), 0.35)
    # Item pickup: a soft blip up.
    n = int(0.12 * SR)
    out["pickup"] = (fade(tri(sweep(523, 1046, n, 0.5), n) * env_exp(n, 0.06)), 0.45)
    # Portal: a rising whoosh with shimmer.
    n = int(0.6 * SR)
    shape = np.sin(np.linspace(0, np.pi, n)) ** 1.2
    rise = sine(sweep(220, 880, n, 1.4), n) * 0.4
    air = lowpass(noise(n), 2500) * 0.5
    out["portal"] = (fade((rise + air) * shape), 0.45)
    # Menu click.
    n = int(0.035 * SR)
    out["click"] = (fade(pulse(1760, n, 0.5) * env_exp(n, 0.008), 1, 3), 0.25)
    # Floor cleared / boss down: a short fanfare.
    fan_notes = [(67, 0.12), (72, 0.12), (76, 0.12), (79, 0.36), (76, 0.12), (79, 0.5)]
    tot = sum(d for _, d in fan_notes) + 0.3
    fan = np.zeros(int(tot * SR))
    pos = 0.0
    for m, d in fan_notes:
        k = int((d + 0.12) * SR)
        s = (pulse(midi(m), k, 0.25) * 0.55 + tri(midi(m - 12), k) * 0.45) * env_adsr(k, 0.005, 0.06, 0.65, 0.08)
        a = int(pos * SR)
        fan[a:a + k] += s[:len(fan) - a]
        pos += d
    out["fanfare"] = (fade(fan), 0.6)
    # Player knocked out: a sad falling line.
    def sad(m):
        k = int(0.2 * SR)
        return pulse(midi(m), k, 0.5) * env_exp(k, 0.12)
    out["down"] = (fade(seq([69, 65, 62, 57], 0.16, sad)), 0.5)
    return out


# ------------------------------------------------------------------ music
def render_song(bpm, bars, chords, melody, style):
    """chords: one or two chords per bar (list of midi triads); melody: list of (midi or None, beats)."""
    beat = 60.0 / bpm
    loop_n = int(round(bars * 4 * beat * SR))
    tail = int(2.0 * SR)
    buf = np.zeros(loop_n + tail)

    def put(sig, at_sec, gain=1.0):
        a = int(round(at_sec * SR))
        end = min(len(buf), a + len(sig))
        buf[a:end] += sig[:end - a] * gain

    # Melody (lead) with a soft echo.
    lead = np.zeros_like(buf)
    pos = 0.0
    for m, beats in melody:
        dur = beats * beat
        if m is not None:
            k = int((dur * 0.92 + 0.08) * SR)
            f = np.full(k, midi(m))
            vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * np.arange(k) / SR) * np.clip((np.arange(k) / SR - 0.15) * 4, 0, 1)
            voice = pulse(f * vib, k, style["duty"]) * 0.65 + tri(f * vib, k) * 0.35
            sig = voice * env_adsr(k, 0.01, 0.12, 0.7, 0.07)
            a = int(round(pos * SR))
            end = min(len(lead), a + k)
            lead[a:end] += sig[:end - a]
        pos += dur
    lead = lowpass(lead, style["lead_cut"])
    d = int(0.75 * beat * SR)
    echo = np.zeros_like(lead)
    echo[d:] = lead[:-d] * 0.28
    buf += (lead + echo) * style["lead"]

    # Chords per half bar: bass and arpeggio.
    halves = []
    for c in chords:
        halves += [c, c] if not isinstance(c[0], list) else c
    for h, triad in enumerate(halves):
        t0 = h * 2 * beat
        root = triad[0] - 12
        # Bass
        for b in style["bass_beats"]:
            k = int(beat * style["bass_len"] * SR)
            m = root + (7 if b in style.get("bass_fifth", []) else 0)
            sig = tri(midi(m), k) * env_adsr(k, 0.005, 0.1, 0.7, 0.04)
            put(sig, t0 + b * beat, style["bass"])
        # Arpeggio
        if style["arp"] > 0:
            pattern = [0, 1, 2, 1] if style["arp_rate"] == 2 else [0, 1, 2, 1, 2, 1, 0, 1]
            step = 2 * beat / len(pattern)
            for i, idx in enumerate(pattern):
                k = int(step * 1.6 * SR)
                m = triad[idx] + 12
                sig = sine(midi(m), k) * env_exp(k, step * 0.9)
                put(sig, t0 + i * step, style["arp"])
        # Pad
        if style.get("pad", 0) > 0:
            k = int(2 * beat * SR)
            sig = sum(sine(midi(m), k) for m in triad) / 3 * env_adsr(k, 0.15, 0.3, 0.8, 0.25)
            put(lowpass(sig, 1800), t0, style["pad"])

    # Drums
    total_beats = bars * 4
    for b in range(total_beats * 2):  # eighth notes
        tb = b * beat / 2
        in_bar = b % 8
        if in_bar in style["kick"]:
            k = int(0.16 * SR)
            put(sine(sweep(130, 45, k, 0.5), k) * env_exp(k, 0.07), tb, style["drums"])
        if in_bar in style["snare"]:
            k = int(0.15 * SR)
            sn = highpass(noise(k), 900) * env_exp(k, 0.05) * 0.8 + sine(190, k) * env_exp(k, 0.03) * 0.4
            put(sn, tb, style["drums"] * 0.8)
        if style["hats"]:
            k = int(0.04 * SR)
            put(highpass(noise(k), 6000) * env_exp(k, 0.012), tb, style["drums"] * 0.35 * (1.0 if in_bar % 2 == 0 else 0.6))

    # Wrap the tail round so the loop is seamless.
    buf[:tail] += buf[loop_n:loop_n + tail]
    song = buf[:loop_n]
    return lowpass(song, 7000, 1)


def music():
    C, Am, F, G = [60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]
    town_mel = [
        (76, 1), (79, 1), (81, 1), (79, 1),
        (76, 1.5), (74, .5), (72, 2),
        (69, 1), (72, 1), (74, 1), (77, 1),
        (76, 2), (74, 2),
        (76, 1), (79, 1), (84, 1.5), (83, .5),
        (81, 1), (79, 1), (76, 2),
        (77, 1), (76, 1), (74, 1), (71, 1),
        (72, 3), (None, 1),
    ]
    town = render_song(96, 8, [C, Am, F, G, C, Am, [F, G], C], town_mel, dict(
        duty=0.25, lead=0.5, lead_cut=3500, bass=0.45, bass_beats=[0, 1], bass_len=0.9, bass_fifth=[1],
        arp=0.22, arp_rate=4, pad=0.18, drums=0.0, kick=[], snare=[], hats=False))

    Gm, D, Em, Cc = [55, 59, 62], [50, 54, 57], [52, 55, 59], [48, 52, 55]
    field_mel = [
        (71, .5), (74, .5), (79, 1), (76, .5), (74, .5), (71, 1),
        (69, 1), (74, .5), (76, .5), (78, 1), (76, 1),
        (79, 1), (76, 1), (71, 1), (76, 1),
        (74, 1.5), (72, .5), (71, 1), (69, 1),
        (71, .5), (74, .5), (79, 1), (81, .5), (79, .5), (74, 1),
        (78, 1), (76, .5), (74, .5), (69, 2),
        (76, 1), (79, 1), (76, 1), (72, 1),
        (74, 2), (69, 1), (66, 1),
    ]
    field = render_song(124, 8, [Gm, D, Em, Cc, Gm, D, Cc, D], field_mel, dict(
        duty=0.25, lead=0.5, lead_cut=4200, bass=0.5, bass_beats=[0, 0.5, 1, 1.5], bass_len=0.45, bass_fifth=[1],
        arp=0.12, arp_rate=4, pad=0.0, drums=0.55, kick=[0, 4, 5], snare=[2, 6], hats=True))

    Amn, Fb, Gb, Emn, E = [57, 60, 64], [53, 57, 60], [55, 59, 62], [52, 55, 59], [52, 56, 59]
    battle_mel = [
        (69, .5), (72, .5), (76, 1), (74, .5), (72, .5), (71, 1),
        (72, 1), (69, .5), (72, .5), (77, 2),
        (74, 1), (71, .5), (74, .5), (79, 1), (77, 1),
        (76, 2), (71, 1), (67, 1),
        (81, 1), (79, .5), (76, .5), (72, 1), (76, 1),
        (77, 1), (76, .5), (72, .5), (69, 2),
        (71, 1), (74, 1), (79, 1), (83, 1),
        (76, 1.5), (74, .5), (71, 1), (68, 1),
    ]
    battle = render_song(138, 8, [Amn, Fb, Gb, Emn, Amn, Fb, Gb, E], battle_mel, dict(
        duty=0.125, lead=0.45, lead_cut=4500, bass=0.55, bass_beats=[0, 0.5, 1, 1.5], bass_len=0.42, bass_fifth=[],
        arp=0.1, arp_rate=4, pad=0.12, drums=0.6, kick=[0, 3, 4], snare=[2, 6], hats=True))
    return {"town": town, "field": field, "battle": battle}


# ------------------------------------------------------------------ town ambience
def ambient():
    """Town life: birds, chickens, wings, Gaspar's hammer. Uses its own random
    numbers so adding these didn't change any older sound."""
    arng = np.random.default_rng(31)
    def anoise(n):
        return arng.uniform(-1, 1, n)
    out = {}
    # Birdsong: three quick rising-then-falling whistles.
    parts = []
    for f0, f1, d in [(2600, 3400, 0.07), (3000, 2400, 0.06), (2800, 3800, 0.09)]:
        n = int(d * SR)
        parts.append(sine(sweep(f0, f1, n, 0.8), n) * np.sin(np.linspace(0, np.pi, n)) ** 1.5)
        parts.append(np.zeros(int(0.035 * SR)))
    out["chirp"] = (fade(np.concatenate(parts)), 0.35)
    # A chicken: two short reedy "bwok"s.
    parts = []
    for f, d in [(520, 0.09), (440, 0.14)]:
        n = int(d * SR)
        tone = pulse(sweep(f * 1.2, f, n, 0.6), n, 0.3) * 0.6 + lowpass(anoise(n), 1800) * 0.25
        parts.append(lowpass(tone, 2400) * env_exp(n, d * 0.5))
        parts.append(np.zeros(int(0.05 * SR)))
    out["cluck"] = (fade(np.concatenate(parts)), 0.45)
    # Wings: a burst of soft flaps.
    n = int(0.45 * SR)
    flaps = (np.sin(np.linspace(0, 12 * np.pi, n)) > 0.2).astype(float) * np.exp(-np.linspace(0, 4, n))
    out["flutter"] = (fade(lowpass(anoise(n), 1400) * flaps), 0.4)
    # Hammer on anvil: a bright ringing clink.
    n = int(0.5 * SR)
    ring = (sine(1760, n) * 0.5 + sine(2637, n) * 0.35 + sine(3951, n) * 0.2) * env_exp(n, 0.09)
    tick = highpass(anoise(n), 2500) * env_exp(n, 0.006) * 0.6
    out["clink"] = (fade(mix(ring, tick)), 0.5)
    return out


if __name__ == "__main__":
    total = 0.0
    for name, (sig, peak) in sfx().items():
        secs = save(name, sig, peak)
        total += secs
        print(f"sfx   {name:8} {secs:5.2f}s")
    for name, sig in music().items():
        secs = save(name, sig, 0.7, trim=False)
        print(f"music {name:8} {secs:5.2f}s")
    for name, (sig, peak) in ambient().items():
        secs = save(name, sig, peak)
        print(f"town  {name:8} {secs:5.2f}s")
