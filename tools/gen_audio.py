"""Generates all music (.ogg) and sound effects (.wav).  Run:  python3 tools/gen_audio.py
Needs numpy, scipy and ffmpeg (with libvorbis) for the OGG music files."""
import os, re, subprocess, tempfile
import numpy as np
from scipy.io import wavfile
from scipy.signal import lfilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)

SR = 32000          # music
SFX_SR = 22050      # effects

NOTE_IDX = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6,
            "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def midi(name):
    m = re.match(r"([A-G][#b]?)(-?\d)", name)
    return 12 * (int(m.group(2)) + 1) + NOTE_IDX[m.group(1)]


def name_of(mi):
    inv = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
    return "%s%d" % (inv[mi % 12], mi // 12 - 1)


def freq(name):
    return 440.0 * 2 ** ((midi(name) - 69) / 12.0)


def tr(name, semis):
    return name_of(midi(name) + semis)


# ------------------------------------------------------------------ synthesis primitives
def wave(kind, f, n, sr, duty=0.5, vib=0.0):
    t = np.arange(n) / sr
    if vib:
        ph = np.cumsum(f * (1 + vib * np.sin(2 * np.pi * 5.5 * t))) / sr
    else:
        ph = f * t
    ph = ph % 1.0
    if kind == "square":
        return np.where(ph < duty, 1.0, -1.0)
    if kind == "tri":
        return 4 * np.abs(ph - 0.5) - 1
    if kind == "saw":
        return 2 * ph - 1
    if kind == "sine":
        return np.sin(2 * np.pi * ph)
    raise ValueError(kind)


def adsr(n, sr, a=0.005, d=0.05, s=0.7, r=0.05):
    e = np.full(n, s)
    na = min(int(a * sr), n)
    nd = min(int(d * sr), n - na)
    nr = min(int(r * sr), n)
    if na > 0:
        e[:na] = np.linspace(0, 1, na, endpoint=False)
    if nd > 0:
        e[na:na + nd] = np.linspace(1, s, nd, endpoint=False)
    if nr > 0:
        e[n - nr:] *= np.linspace(1, 0, nr)
    return e


def add(buf, sr, t0, sig):
    i0 = int(t0 * sr)
    if i0 >= len(buf):
        return
    n = min(len(sig), len(buf) - i0)
    buf[i0:i0 + n] += sig[:n]


def note(buf, sr, t0, dur, f, kind, vol, duty=0.5, vib=0.0, **env):
    n = max(int(dur * sr), 1)
    sig = wave(kind, f, n, sr, duty, vib) * adsr(n, sr, **env) * vol
    add(buf, sr, t0, sig)


def tokens(buf, sr, toks, t0, step, kind, vol, **kw):
    toks = toks.split()
    i = 0
    while i < len(toks):
        tk = toks[i]
        if tk in ("r", "."):
            i += 1
            continue
        j = i + 1
        while j < len(toks) and toks[j] == "-":
            j += 1
        note(buf, sr, t0 + i * step, (j - i) * step, freq(tk), kind, vol, **kw)
        i = j


def kick(buf, sr, t0, vol=0.5):
    n = int(0.16 * sr)
    t = np.arange(n) / sr
    f = 45 + 120 * np.exp(-t * 32)
    ph = 2 * np.pi * np.cumsum(f) / sr
    add(buf, sr, t0, np.sin(ph) * np.exp(-t * 17) * vol)


def snare(buf, sr, t0, vol=0.3):
    n = int(0.16 * sr)
    t = np.arange(n) / sr
    s = rng.uniform(-1, 1, n) * np.exp(-t * 22) + 0.5 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 30)
    add(buf, sr, t0, s * vol)


def hat(buf, sr, t0, vol=0.1):
    n = int(0.05 * sr)
    t = np.arange(n) / sr
    add(buf, sr, t0, rng.uniform(-1, 1, n) * np.exp(-t * 90) * vol)


def lowpass(x, a):
    """one-pole low-pass, a in (0,1): smaller = darker"""
    return lfilter([a], [1, a - 1], x)


def norm(x, peak=0.85):
    m = np.max(np.abs(x))
    return x / m * peak if m > 0 else x


def save_ogg(buf, name):
    buf = norm(buf)
    # short fade at both ends to avoid clicks
    f = int(0.004 * SR)
    buf[:f] *= np.linspace(0, 1, f)
    buf[-f:] *= np.linspace(1, 0, f)
    pcm = (buf * 32767).astype(np.int16)
    with tempfile.TemporaryDirectory() as d:
        w = os.path.join(d, "t.wav")
        wavfile.write(w, SR, pcm)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis",
                        "-q:a", "3", os.path.join(OUT, name + ".ogg")], check=True)


def save_wav(buf, name, sr=SFX_SR, peak=0.8):
    buf = norm(buf, peak)
    pcm = (buf * 32767).astype(np.int16)
    wavfile.write(os.path.join(OUT, name + ".wav"), sr, pcm)


# ------------------------------------------------------------------ MUSIC
CHORDS = {
    "Am": ["A3", "C4", "E4"], "F": ["F3", "A3", "C4"], "C": ["C4", "E4", "G4"],
    "G": ["G3", "B3", "D4"], "Dm": ["D4", "F4", "A4"], "E": ["E4", "G#4", "B4"],
    "Bb": ["Bb3", "D4", "F4"], "Gm": ["G3", "Bb3", "D4"], "A": ["A3", "C#4", "E4"],
    "Em": ["E4", "G4", "B4"], "D": ["D4", "F#4", "A4"], "B": ["B3", "D#4", "F#4"],
}


def drums(buf, step, bars, kicks, snares, hats=True, kv=0.5, sv=0.28, hv=0.09):
    for b in range(bars):
        for s in range(8):
            t = (b * 8 + s) * step
            if s in kicks:
                kick(buf, SR, t, kv)
            if s in snares:
                snare(buf, SR, t, sv)
            if hats:
                hat(buf, SR, t, hv * (1.4 if s % 2 == 0 else 0.8))


def arp(buf, step, chords, pattern, kind, vol, octave=0, **kw):
    for b, ch in enumerate(chords):
        tones = CHORDS[ch]
        for s in range(8):
            f = freq(tr(tones[pattern[s % len(pattern)]], octave))
            note(buf, SR, (b * 8 + s) * step, step * 0.9, f, kind, vol, **kw)


def bassline(buf, step, roots, pattern, kind, vol, **kw):
    # pattern: per step -> None | 0 (root) | 12 (octave) | 7 (fifth)
    for b, r in enumerate(roots):
        for s in range(8):
            p = pattern[s]
            if p is None:
                continue
            note(buf, SR, (b * 8 + s) * step, step * 0.85, freq(tr(r, p)), kind, vol, **kw)


def melody(buf, step, bars_tokens, kind, vol, **kw):
    for b, line in enumerate(bars_tokens):
        tokens(buf, SR, line, b * 8 * step, step, kind, vol, **kw)


def music_level():
    step = 0.25                       # 120 BPM, 8th notes
    bars = 16
    buf = np.zeros(int(bars * 8 * step * SR))
    prog = ["Am", "F", "C", "G", "Am", "F", "E", "E", "Dm", "Am", "F", "G", "Dm", "Am", "E", "E"]
    roots = ["A2", "F2", "C3", "G2", "A2", "F2", "E2", "E2", "D2", "A2", "F2", "G2", "D2", "A2", "E2", "E2"]
    bassline(buf, step, roots, [0, 0, 12, 0, 7, 0, 12, 0], "tri", 0.40, a=0.003, d=0.08, s=0.5, r=0.04)
    arp(buf, step, prog, [0, 1, 2, 1, 0, 1, 2, 1], "square", 0.045, octave=12, duty=0.125, a=0.002, d=0.10, s=0.0, r=0.02)
    mel = [
        "A4 - C5 - E5 - D5 C5", "C5 - A4 - F4 - A4 C5", "E5 - G5 - E5 - D5 C5", "D5 - B4 - G4 - B4 D5",
        "A4 - C5 - E5 - A5 -", "G5 - F5 - E5 - C5 -", "B4 - E5 - G#5 - B5 G#5", "A5 - - - E5 - - r",
        "D5 - F5 - A5 - G5 F5", "E5 - C5 - A4 - C5 E5", "A5 - G5 - F5 - E5 D5", "D5 - G5 - B5 - A5 G5",
        "F5 - D5 - A4 - D5 F5", "E5 - A5 - C6 - B5 A5", "G#5 - B5 - E6 - D6 B5", "E5 - - - - - r r",
    ]
    melody(buf, step, mel, "square", 0.17, duty=0.25, a=0.01, d=0.10, s=0.6, r=0.08)
    drums(buf, step, bars, kicks=(0, 4), snares=(2, 6))
    save_ogg(buf, "music_level")


def music_intro():
    step = 0.6
    bars = 6
    buf = np.zeros(int(bars * 8 * step * SR))
    prog = ["Am", "F", "Dm", "E", "Am", "Am"]
    # drone
    note(buf, SR, 0, len(buf) / SR, freq("A1"), "sine", 0.22, a=1.5, d=0.1, s=1.0, r=2.0)
    # pad
    for b, ch in enumerate(prog):
        for tone in CHORDS[ch]:
            note(buf, SR, b * 8 * step, 8 * step, freq(tr(tone, -12)), "tri", 0.07, a=1.2, d=0.4, s=0.8, r=1.5)
    # harp-like arpeggio
    arp(buf, step, prog, [0, 1, 2, 1, 2, 1, 0, 1], "tri", 0.16, octave=12, a=0.004, d=0.45, s=0.0, r=0.1)
    # flute-like lead
    lead = ["A4 - - - C5 - E5 -", "F5 - - - E5 - C5 -", "D5 - - - F5 - A5 -",
            "G#5 - - - B5 - - -", "A5 - - - E5 - C5 -", "A4 - - - - - - -"]
    melody(buf, step, lead, "sine", 0.20, vib=0.012, a=0.12, d=0.2, s=0.8, r=0.5)
    # wind
    wind = lowpass(rng.uniform(-1, 1, len(buf)), 0.02)
    swell = np.sin(np.linspace(0, np.pi * 3, len(buf))) ** 2
    buf += wind * swell * 3.0
    save_ogg(buf, "music_intro")


def music_boss1():       # Slime King - bouncy, menacing (D minor)
    step = 0.2
    bars = 8
    buf = np.zeros(int(bars * 8 * step * SR))
    prog = ["Dm", "Dm", "Bb", "Bb", "Gm", "A", "Dm", "A"]
    roots = ["D2", "D2", "Bb1", "Bb1", "G2", "A2", "D2", "A2"]
    bassline(buf, step, roots, [0, None, 0, None, 0, None, 12, 0], "square", 0.20, duty=0.5, a=0.002, d=0.06, s=0.3, r=0.03)
    arp(buf, step, prog, [0, 2, 1, 2], "tri", 0.18, octave=0, a=0.003, d=0.12, s=0.0, r=0.02)
    mel = ["D5 F5 A5 F5 D5 F5 A5 -", "G5 - F5 - E5 - D5 -", "Bb4 D5 F5 D5 Bb4 D5 F5 -", "G5 - F5 - D5 - C5 -",
           "G4 Bb4 D5 Bb4 G4 Bb4 D5 -", "A4 C#5 E5 C#5 A4 C#5 E5 A5", "D5 F5 A5 F5 D6 - A5 -", "C#5 - E5 - G5 - A5 -"]
    melody(buf, step, mel, "square", 0.15, duty=0.25, a=0.005, d=0.08, s=0.5, r=0.04)
    drums(buf, step, bars, kicks=(0, 4), snares=(2, 6), kv=0.55, sv=0.3)
    save_ogg(buf, "music_boss1")


def music_boss2():       # Black Knight - marching, dramatic (E minor)
    step = 60 / 130 / 2
    bars = 8
    buf = np.zeros(int(bars * 8 * step * SR))
    prog = ["Em", "Em", "C", "D", "Em", "Em", "B", "B"]
    roots = ["E2", "E2", "C2", "D2", "E2", "E2", "B1", "B1"]
    bassline(buf, step, roots, [0, 0, None, 0, 0, 0, None, 12], "tri", 0.55, a=0.003, d=0.08, s=0.6, r=0.04)
    bassline(buf, step, [tr(r, 12) for r in roots], [0, 0, None, 0, 0, 0, None, 12], "square", 0.07, duty=0.5, a=0.003, d=0.08, s=0.4, r=0.04)
    arp(buf, step, prog, [0, 1, 2, 1, 0, 1, 2, 1], "square", 0.04, octave=12, duty=0.125, a=0.002, d=0.1, s=0.0, r=0.02)
    mel = ["E5 - - - B4 - - -", "G5 - F#5 - E5 - D5 -", "E5 - - - C5 - - -", "F#5 - A5 - F#5 - D5 -",
           "E5 - G5 - B5 - G5 -", "A5 - G5 - F#5 - E5 -", "D#5 - F#5 - B5 - A5 F#5", "D#5 - - - - - r r"]
    melody(buf, step, mel, "square", 0.17, duty=0.5, a=0.01, d=0.1, s=0.7, r=0.08)
    melody(buf, step, [" ".join(tr(t, -12) if t not in ("-", "r") else t for t in line.split()) for line in mel],
           "tri", 0.18, a=0.01, d=0.1, s=0.7, r=0.08)
    drums(buf, step, bars, kicks=(0, 3, 4), snares=(2, 6), kv=0.6, sv=0.34)
    save_ogg(buf, "music_boss2")


def music_boss3():       # Ember Drake - fast and intense (A minor)
    step = 60 / 160 / 2
    bars = 8
    buf = np.zeros(int(bars * 8 * step * SR))
    prog = ["Am", "Am", "F", "G", "Am", "Am", "E", "E"]
    roots = ["A2", "A2", "F2", "G2", "A2", "A2", "E2", "E2"]
    bassline(buf, step, roots, [0, 0, 12, 0, 0, 12, 0, 12], "tri", 0.5, a=0.002, d=0.06, s=0.5, r=0.03)
    arp(buf, step, prog, [0, 1, 2, 1, 2, 1, 0, 1], "square", 0.06, octave=12, duty=0.125, a=0.002, d=0.08, s=0.0, r=0.02)
    mel = ["A5 - E5 A5 C6 - B5 A5", "E5 - A5 - G5 - E5 -", "F5 - A5 C6 - A5 F5 -", "G5 - B5 D6 - B5 G5 -",
           "A5 C6 E6 - D6 C6 B5 A5", "G5 A5 B5 C6 B5 A5 G5 -", "G#5 B5 E6 - D6 B5 G#5 -", "E5 - - - B4 - - -"]
    melody(buf, step, mel, "square", 0.15, duty=0.25, a=0.005, d=0.08, s=0.55, r=0.05)
    drums(buf, step, bars, kicks=(0, 2, 4, 6), snares=(2, 6), kv=0.55, sv=0.32, hv=0.11)
    save_ogg(buf, "music_boss3")


def jingle(name, seq, step, kind="square", vol=0.22, tail=1.5, bass=None, **kw):
    n = int((len(seq.split()) * step + tail) * SR)
    buf = np.zeros(n)
    tokens(buf, SR, seq, 0, step, kind, vol, **kw)
    if bass:
        tokens(buf, SR, bass, 0, step, "tri", 0.3, a=0.01, d=0.1, s=0.7, r=0.3)
    save_ogg(buf, name)


def jingles():
    jingle("jingle_boss", "C5 E5 G5 C6 - - E6 - G6 - - - - -", 0.16, duty=0.25, a=0.01, d=0.1, s=0.7, r=0.2,
           bass="C3 - - - E3 - - - G3 - - - C3 - - -")
    jingle("jingle_death", "A4 - G4 - F4 - E4 - D4 - - - A3 - - -", 0.22, kind="saw", vol=0.16, a=0.02, d=0.15, s=0.6, r=0.3,
           bass="A2 - - - - - - - D2 - - - A1 - - -")
    jingle("jingle_win", "C5 - E5 - G5 - C6 - - - G5 - A5 - B5 - C6 - - - E6 - - - D6 - C6 - - - - - - -", 0.2,
           duty=0.25, a=0.01, d=0.1, s=0.7, r=0.25, tail=2.5,
           bass="C3 - - - G3 - - - C3 - - - F3 - - - G3 - - - C3 - - - - - - - - - - -")


# ------------------------------------------------------------------ SFX
def sweep(f0, f1, dur, kind="square", duty=0.5, vol=1.0, curve=1.0, sr=SFX_SR, decay=3.0):
    n = int(dur * sr)
    t = np.linspace(0, 1, n)
    f = f0 + (f1 - f0) * t ** curve
    ph = np.cumsum(f) / sr
    ph = ph % 1.0
    if kind == "square":
        s = np.where(ph < duty, 1.0, -1.0)
    elif kind == "saw":
        s = 2 * ph - 1
    elif kind == "tri":
        s = 4 * np.abs(ph - 0.5) - 1
    else:
        s = np.sin(2 * np.pi * ph)
    return s * np.exp(-t * decay) * vol


def sfx():
    S = SFX_SR
    save_wav(sweep(300, 760, 0.17, "square", 0.25, decay=2.5), "sfx_jump")

    b = np.zeros(int(0.35 * S))
    note(b, S, 0, 0.07, freq("B5"), "square", 0.8, duty=0.25, a=0.002, d=0.02, s=0.8, r=0.01)
    note(b, S, 0.07, 0.28, freq("E6"), "square", 0.8, duty=0.25, a=0.002, d=0.2, s=0.3, r=0.1)
    save_wav(b, "sfx_coin")

    n = int(0.14 * S); t = np.arange(n) / S
    save_wav(np.sin(2 * np.pi * (140 - 400 * t) * t) * np.exp(-t * 20) + rng.uniform(-1, 1, n) * np.exp(-t * 60) * 0.5, "sfx_block")

    n = int(0.2 * S); t = np.arange(n) / S
    save_wav(sweep(420, 70, 0.2, "square", 0.5, decay=4) + rng.uniform(-1, 1, n) * np.exp(-t * 70) * 0.5, "sfx_stomp")

    n = int(0.4 * S); t = np.arange(n) / S
    save_wav(sweep(520, 110, 0.4, "saw", decay=3.5) + rng.uniform(-1, 1, n) * np.exp(-t * 14) * 0.35, "sfx_hurt")

    b = np.zeros(int(0.7 * S))
    for i, nn in enumerate(["C5", "E5", "G5", "C6", "E6", "G6"]):
        note(b, S, i * 0.065, 0.18, freq(nn), "square", 0.6, duty=0.25, a=0.002, d=0.1, s=0.3, r=0.08)
    save_wav(b + sweep(150, 600, 0.5, "sine", vol=0.5, decay=2.0)[: len(b)] if False else b, "sfx_power")

    b = np.zeros(int(1.4 * S))
    note(b, S, 0, 1.3, freq("A2"), "tri", 0.7, vib=0.02, a=0.15, d=0.3, s=0.7, r=0.5)
    note(b, S, 0.0, 1.3, freq("E3"), "tri", 0.45, vib=0.02, a=0.15, d=0.3, s=0.7, r=0.5)
    for i, nn in enumerate(["A5", "C6", "E6", "A6"]):
        note(b, S, 0.35 + i * 0.12, 0.6, freq(nn), "sine", 0.4, a=0.002, d=0.5, s=0.0, r=0.1)
    save_wav(b, "sfx_heart")

    b = np.zeros(int(1.1 * S))
    for i, nn in enumerate(["E5", "B5", "E6"]):
        note(b, S, i * 0.16, 0.9, freq(nn), "sine", 0.6, a=0.002, d=0.8, s=0.0, r=0.1)
        note(b, S, i * 0.16, 0.5, freq(nn) * 2.01, "sine", 0.2, a=0.002, d=0.4, s=0.0, r=0.05)
    save_wav(b, "sfx_checkpoint")

    n = int(0.35 * S); t = np.arange(n) / S
    save_wav(sweep(240, 55, 0.35, "square", 0.5, decay=5) + lowpass(rng.uniform(-1, 1, n), 0.4) * np.exp(-t * 9), "sfx_boss_hit")

    n = int(1.6 * S); t = np.arange(n) / S
    boom = lowpass(rng.uniform(-1, 1, n), 0.12) * np.exp(-t * 2.2) * 2.5
    save_wav(boom + sweep(260, 30, 1.6, "saw", decay=2.2, vol=0.4), "sfx_boss_die")

    n = int(0.35 * S); t = np.linspace(0, 1, n)
    nz = lowpass(rng.uniform(-1, 1, n), 0.3 + 0.5 * t.mean())
    save_wav(nz * np.sin(np.pi * t) ** 0.6 + sweep(200, 900, 0.35, "saw", vol=0.2, decay=1.0), "sfx_fireball")

    n = int(0.7 * S); t = np.arange(n) / S
    save_wav(np.sin(2 * np.pi * (60 - 20 * t) * t * 2) * np.exp(-t * 6) + lowpass(rng.uniform(-1, 1, n), 0.2) * np.exp(-t * 7) * 1.2, "sfx_gate_slam")

    n = int(1.0 * S); t = np.linspace(0, 1, n)
    rum = lowpass(rng.uniform(-1, 1, n), 0.08) * np.sin(np.pi * t) * 3.0
    save_wav(rum + 0.2 * np.sin(2 * np.pi * 55 * np.arange(n) / S) * np.sin(np.pi * t), "sfx_gate_open")

    save_wav(note_buf(0.035, "C6", "square", 0.5, duty=0.25), "sfx_blip", peak=0.35)

    b = np.zeros(int(0.12 * S))
    note(b, S, 0, 0.05, freq("E5"), "square", 0.7, duty=0.25, a=0.001, d=0.03, s=0.3, r=0.01)
    note(b, S, 0.05, 0.06, freq("B5"), "square", 0.7, duty=0.25, a=0.001, d=0.03, s=0.3, r=0.01)
    save_wav(b, "sfx_next", peak=0.5)

    n = int(2.8 * S); t = np.arange(n) / S
    rum = lowpass(rng.uniform(-1, 1, n), 0.05) * (np.exp(-t * 1.1) * 3.0)
    crack = rng.uniform(-1, 1, n) * np.exp(-t * 28) * 1.1
    save_wav(rum + crack, "sfx_thunder")

    n = int(0.25 * S); t = np.arange(n) / S
    save_wav(np.sin(2 * np.pi * (100 - 150 * t) * t) * np.exp(-t * 14) + lowpass(rng.uniform(-1, 1, n), 0.25) * np.exp(-t * 30) * 0.6, "sfx_thud")

    save_wav(sweep(180, 900, 0.45, "square", 0.25, decay=0.6, curve=2.0, vol=0.8), "sfx_windup")
    save_wav(sweep(900, 90, 0.7, "sine", decay=2.0), "sfx_fall")


def note_buf(dur, nn, kind, vol, **kw):
    b = np.zeros(int(dur * SFX_SR))
    note(b, SFX_SR, 0, dur, freq(nn), kind, vol, a=0.001, d=0.01, s=0.8, r=0.01, **kw)
    return b



# ------------------------------------------------------------------ shop / map music + extra sfx
def music_shop():        # cheerful lute (C major)
    step = 0.268
    bars = 8
    buf = np.zeros(int(bars * 8 * step * SR))
    prog = ["C", "Am", "F", "G", "C", "Am", "Dm", "G"]
    roots = ["C3", "A2", "F2", "G2", "C3", "A2", "D3", "G2"]
    bassline(buf, step, roots, [0, None, 7, None, 0, None, 7, None], "tri", 0.42, a=0.003, d=0.15, s=0.2, r=0.05)
    arp(buf, step, prog, [0, 1, 2, 1], "tri", 0.10, octave=0, a=0.003, d=0.12, s=0.0, r=0.03)
    mel = ["E5 G5 E5 C5 D5 E5 G5 -", "A4 C5 E5 C5 A4 C5 E5 -", "A4 C5 F5 C5 A4 C5 F5 -", "B4 D5 G5 D5 B4 D5 G5 -",
           "E5 G5 C6 G5 E5 G5 C6 -", "E5 A5 E5 C5 A4 C5 E5 -", "F5 D5 A4 D5 F5 A5 F5 -", "D5 G5 B5 G5 D5 B4 G4 -"]
    melody(buf, step, mel, "square", 0.15, duty=0.25, a=0.003, d=0.12, s=0.15, r=0.05)
    for b in range(bars):
        for s_ in range(8):
            if s_ % 2 == 1:
                hat(buf, SR, (b * 8 + s_) * step, 0.05)
    save_ogg(buf, "music_shop")


def music_map():         # soft, adventurous (E minor)
    step = 0.333
    bars = 8
    buf = np.zeros(int(bars * 8 * step * SR))
    prog = ["Em", "C", "G", "D", "Em", "C", "D", "Em"]
    for b, ch in enumerate(prog):
        for tone in CHORDS[ch]:
            note(buf, SR, b * 8 * step, 8 * step, freq(tr(tone, -12)), "tri", 0.07, a=0.8, d=0.3, s=0.8, r=0.8)
    arp(buf, step, prog, [0, 1, 2, 1, 2, 1, 0, 1], "tri", 0.15, octave=12, a=0.004, d=0.4, s=0.0, r=0.08)
    lead = ["B4 - - - E5 - G5 -", "G5 - - - E5 - C5 -", "D5 - B4 - D5 - G5 -", "F#5 - - - A5 - F#5 -",
            "B4 - E5 - G5 - B5 -", "A5 - G5 - E5 - C5 -", "D5 - F#5 - A5 - F#5 D5", "E5 - - - - - - -"]
    melody(buf, step, lead, "sine", 0.22, vib=0.012, a=0.08, d=0.2, s=0.8, r=0.4)
    save_ogg(buf, "music_map")


def sfx_extra():
    S = SFX_SR
    n = int(0.18 * S); t = np.linspace(0, 1, n)
    nz = rng.uniform(-1, 1, n)
    hp = nz - lowpass(nz, 0.25)
    save_wav(hp * np.sin(np.pi * t) ** 0.7 + sweep(1100, 300, 0.18, "sine", vol=0.25, decay=3.0), "sfx_slash", peak=0.7)

    b = np.zeros(int(0.6 * S))
    for i, nn in enumerate(["E6", "G6", "C7"]):
        note(b, S, i * 0.06, 0.2, freq(nn), "square", 0.5, duty=0.25, a=0.001, d=0.1, s=0.3, r=0.05)
    note(b, S, 0.18, 0.4, 2093.0, "sine", 0.5, a=0.001, d=0.35, s=0.0, r=0.05)
    save_wav(b, "sfx_buy")

    b = np.zeros(int(0.26 * S))
    note(b, S, 0.0, 0.11, 220.0, "square", 0.6, duty=0.5, a=0.001, d=0.05, s=0.6, r=0.02)
    note(b, S, 0.11, 0.14, 165.0, "square", 0.6, duty=0.5, a=0.001, d=0.05, s=0.6, r=0.04)
    save_wav(b, "sfx_deny", peak=0.6)

    b = np.zeros(int(1.0 * S))
    for i, nn in enumerate(["C6", "G6"]):
        note(b, S, i * 0.15, 0.8, freq(nn), "sine", 0.6, a=0.001, d=0.7, s=0.0, r=0.1)
        note(b, S, i * 0.15, 0.4, freq(nn) * 2.76, "sine", 0.15, a=0.001, d=0.3, s=0.0, r=0.05)
    save_wav(b, "sfx_open", peak=0.7)

    b = np.zeros(int(0.7 * S))
    n = int(0.3 * S); t = np.arange(n) / S
    add(b, S, 0, lowpass(rng.uniform(-1, 1, n), 0.18) * np.exp(-t * 8) * 1.5)
    for i, nn in enumerate(["A4", "C5", "E5", "A5"]):
        note(b, S, 0.08 + i * 0.1, 0.3, freq(nn), "tri", 0.45, a=0.003, d=0.25, s=0.0, r=0.05)
    save_wav(b, "sfx_map", peak=0.7)

    n = int(0.5 * S); t = np.arange(n) / S
    sig = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((740, 1.0), (1495, 0.6), (2230, 0.4), (3120, 0.25)))
    save_wav(sig * np.exp(-t * 9) + rng.uniform(-1, 1, n) * np.exp(-t * 90) * 0.6, "sfx_clang", peak=0.7)

    b = np.zeros(int(0.6 * S))
    for i, nn in enumerate(["C5", "E5", "G5", "C6", "E6"]):
        note(b, S, i * 0.065, 0.3, freq(nn), "square", 0.5, duty=0.25, a=0.001, d=0.15, s=0.3, r=0.1)
    note(b, S, 0.33, 0.27, freq("G6"), "sine", 0.35, a=0.001, d=0.25, s=0.0, r=0.05)
    save_wav(b, "sfx_up")



# ------------------------------------------------------------------ V3: final boss music, ending music, new sfx
def music_boss4():       # The Hollow King - dread (A phrygian)
    step = 0.3
    bars = 8
    buf = np.zeros(int(bars * 8 * step * SR))
    roots = ["A1", "A1", "Bb1", "A1", "F1", "F1", "E1", "E1"]
    bassline(buf, step, roots, [0, None, 0, None, 0, None, 12, None], "saw", 0.22, a=0.003, d=0.12, s=0.5, r=0.05)
    bassline(buf, step, roots, [0, 0, 0, 0, 0, 0, 0, 0], "tri", 0.30, a=0.003, d=0.1, s=0.7, r=0.04)
    for b, r in enumerate(roots):
        for s_ in (0, 4):
            t0 = (b * 8 + s_) * step
            for semis in (12, 18, 19):          # root, tritone, fifth: dissonant stab
                note(buf, SR, t0, step * 1.8, freq(tr(r, semis)), "saw", 0.045, a=0.004, d=0.25, s=0.1, r=0.1)
    mel = ["A5 - - - Bb5 - A5 -", "E5 - D#5 - E5 - - -", "F5 - E5 - D5 - Bb4 -", "A4 - - - - - - -",
           "A5 - C6 - Bb5 - A5 -", "G#5 - A5 - E5 - - -", "F5 - D#5 - E5 - C5 -", "B4 - - - - - - -"]
    melody(buf, step, mel, "sine", 0.20, vib=0.02, a=0.05, d=0.2, s=0.7, r=0.3)
    drums(buf, step, bars, kicks=(0, 3, 4), snares=(4,), hats=False, kv=0.75, sv=0.36)
    rum = lowpass(rng.uniform(-1, 1, len(buf)), 0.03) * 1.6
    buf += rum
    save_ogg(buf, "music_boss4")


def music_ending():      # dawn - hopeful (C major)
    step = 0.333
    bars = 16
    buf = np.zeros(int(bars * 8 * step * SR))
    prog = ["C", "G", "Am", "F", "C", "G", "F", "G", "C", "Am", "F", "G", "F", "G", "C", "C"]
    roots = ["C3", "G2", "A2", "F2", "C3", "G2", "F2", "G2", "C3", "A2", "F2", "G2", "F2", "G2", "C3", "C3"]
    for b, ch in enumerate(prog):
        for tone in CHORDS[ch]:
            note(buf, SR, b * 8 * step, 8 * step, freq(tr(tone, -12)), "tri", 0.07, a=0.9, d=0.3, s=0.85, r=0.9)
    bassline(buf, step, roots, [0, None, 7, None, 0, None, 7, None], "tri", 0.34, a=0.003, d=0.15, s=0.2, r=0.05)
    arp(buf, step, prog, [0, 1, 2, 1, 2, 1, 0, 1], "tri", 0.15, octave=12, a=0.004, d=0.4, s=0.0, r=0.08)
    lead = ["E5 - G5 - C6 - B5 A5", "G5 - - - D5 - G5 -", "A5 - C6 - E6 - D6 C6", "A5 - - - F5 - A5 C6",
            "E6 - - - D6 - C6 -", "B5 - D6 - G5 - B5 -", "A5 - C6 - F6 - E6 C6", "D6 - - - B5 - G5 -",
            "C6 - E6 - G6 - E6 C6", "A5 - E6 - C6 - A5 -", "F5 - A5 - C6 - F6 -", "G6 - D6 - B5 - G5 -",
            "A5 - C6 - A5 - F5 -", "B5 - D6 - B5 - G5 -", "E6 - C6 - G5 - E5 -", "C6 - - - - - - -"]
    melody(buf, step, lead, "sine", 0.22, vib=0.012, a=0.08, d=0.2, s=0.8, r=0.5)
    for b in range(bars):
        note(buf, SR, b * 8 * step, 1.6, freq("C7"), "sine", 0.05, a=0.002, d=1.4, s=0.0, r=0.1)
    # slow crescendo
    ramp = np.linspace(0.55, 1.0, len(buf))
    buf *= ramp
    save_ogg(buf, "music_ending")


def sfx_v3():
    S = SFX_SR
    n = int(1.5 * S); t = np.arange(n) / S
    trem = 1.0 + 0.6 * np.sin(2 * np.pi * 28 * t)
    growl = sweep(125, 48, 1.5, "saw", decay=0.9, vol=0.9) * trem
    breath = lowpass(rng.uniform(-1, 1, n), 0.10) * np.exp(-t * 1.2) * 2.4
    save_wav(growl + breath, "sfx_roar", peak=0.9)

    n = int(0.4 * S); t = np.arange(n) / S
    save_wav(lowpass(rng.uniform(-1, 1, n), 0.35) * np.exp(-t * 9) * 1.5 + sweep(90, 320, 0.4, "square", 0.5, decay=6, vol=0.5), "sfx_tendril")

    n = int(0.45 * S); t = np.linspace(0, 1, n)
    nz = lowpass(rng.uniform(-1, 1, n), 0.12 + 0.6 * t.mean())
    save_wav(nz * np.sin(np.pi * t) ** 0.7 * 1.6 + sweep(1300, 220, 0.45, "sine", vol=0.4, decay=1.5), "sfx_teleport")

    b = np.zeros(int(1.0 * S))
    add(b, S, 0, sweep(140, 300, 0.22, "saw", vol=0.35, decay=2.0))
    for i, nn in enumerate(["E6", "G6", "C7", "E7"]):
        note(b, S, 0.2 + i * 0.07, 0.5, freq(nn), "square", 0.4, duty=0.25, a=0.001, d=0.25, s=0.1, r=0.1)
    note(b, S, 0.25, 0.7, 2093.0, "sine", 0.4, a=0.001, d=0.6, s=0.0, r=0.05)
    save_wav(b, "sfx_chest", peak=0.8)

    n = int(0.55 * S); t = np.arange(n) / S
    crack = rng.uniform(-1, 1, n) * (np.exp(-t * 30) + 0.7 * np.exp(-((t - 0.25) * 28) ** 2))
    save_wav(crack + 0.5 * np.sin(2 * np.pi * (92 + 6 * np.sin(t * 40)) * t) * np.exp(-t * 6), "sfx_creak", peak=0.7)

    n = int(0.9 * S); t = np.linspace(0, 1, n)
    flame = lowpass(rng.uniform(-1, 1, n), 0.18) * np.sin(np.pi * t) ** 0.6 * 2.0
    crackle = rng.uniform(-1, 1, n) * (rng.uniform(0, 1, n) > 0.985) * 0.8
    save_wav(flame + crackle, "sfx_fire", peak=0.7)

    n = int(0.45 * S); t = np.arange(n) / S
    nz = rng.uniform(-1, 1, n)
    hp = nz - lowpass(nz, 0.3)
    save_wav(hp * np.exp(-t * 7) * 2.0 + sweep(3200, 180, 0.45, "square", 0.5, decay=5, vol=0.5), "sfx_zap", peak=0.9)

    n = int(0.3 * S); t = np.linspace(0, 1, n)
    f = 2600 - 800 * t + 120 * np.sin(2 * np.pi * 22 * t)
    ph = np.cumsum(f) / S
    save_wav(np.where((ph % 1.0) < 0.3, 1.0, -1.0) * np.sin(np.pi * t) * 0.8, "sfx_screech", peak=0.55)


if __name__ == "__main__":
    music_level()
    music_intro()
    music_boss1()
    music_boss2()
    music_boss3()
    jingles()
    sfx()
    sfx_extra()
    music_shop()
    music_map()
    music_boss4()
    music_ending()
    sfx_v3()
    total = 0
    for f in sorted(os.listdir(OUT)):
        sz = os.path.getsize(os.path.join(OUT, f))
        total += sz
        print("%-22s %7.1f KB" % (f, sz / 1024))
    print("total %.2f MB" % (total / 1048576))
