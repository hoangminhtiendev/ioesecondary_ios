"""Three alternative loading-loop styles: chiptune, steelpan, polka.

Usage: python3 variants.py <style> <out.wav>
Each is 8 bars of 4/4, wraps its tail onto the start for a seamless loop,
and is scaled to Musicgame1's loudness (RMS ~0.14).
"""
import sys
import wave
import numpy as np

SR = 44100
NAMES = {"C": 0, "C#": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "Ab": 8, "A": 9, "Bb": 10, "B": 11}


def hz(name):
    m = 12 * (int(name[-1]) + 1) + NAMES[name[:-1]]
    return 440.0 * 2 ** ((m - 69) / 12)


class Mix:
    def __init__(self, bpm, beats=32):
        self.beat = 60 / bpm
        self.n = int(round(beats * self.beat * SR))
        self.lr = np.zeros((self.n, 2))

    def add(self, sig, beat, gain=1.0, pan=0.0):
        start = int(round(beat * self.beat * SR)) % self.n
        idx = (start + np.arange(len(sig))) % self.n
        np.add.at(self.lr[:, 0], idx, sig * gain * (1 - pan))
        np.add.at(self.lr[:, 1], idx, sig * gain * (1 + pan))

    def save(self, path, drive=1.2):
        s = np.tanh(self.lr * drive) / np.tanh(drive)
        s *= 0.14 / np.sqrt((s ** 2).mean())
        s = np.clip(s, -0.95, 0.95)
        with wave.open(path, "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes((s * 32767).astype(np.int16).tobytes())
        print(f"{path}: {self.n / SR:.2f}s")


def t_of(length):
    return np.arange(int(length * SR)) / SR


def adsr(length, a=0.004, d=0.3):
    t = t_of(length)
    return np.minimum(t / a, 1) * np.exp(-t / d)


def gate(length, a=0.003, r=0.02):
    t = t_of(length)
    return np.minimum(np.minimum(t / a, 1), np.clip((length - t) / r, 0, 1))


def phase(f, t, vib=0.0, rate=6.0):
    freq = f * (1 + vib * np.sin(2 * np.pi * rate * t)) if np.isscalar(f) else f
    return 2 * np.pi * np.cumsum(np.broadcast_to(freq, t.shape)) / SR


def square(f, length, duty=0.25, vib=0.0):
    t = t_of(length)
    p = (phase(f, t, vib) / (2 * np.pi)) % 1
    return np.where(p < duty, 1.0, -1.0) * 0.5


def triangle(f, length):
    t = t_of(length)
    p = (phase(f, t) / (2 * np.pi)) % 1
    return 4 * np.abs(p - 0.5) - 1


def saw(f, length, vib=0.0, rate=5.5):
    t = t_of(length)
    p = (phase(f, t, vib, rate) / (2 * np.pi)) % 1
    return 2 * p - 1


def noise(length, seed):
    return np.random.default_rng(seed).standard_normal(int(length * SR))


def lowpass(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


# ---------------------------------------------------------------- chiptune
def chiptune(out):
    m = Mix(150)
    lead = [
        (0, "C5", .5), (.5, "E5", .5), (1, "G5", .5), (1.5, "C6", 1), (2.5, "G5", .5), (3, "A5", .5), (3.5, "G5", .5),
        (4, "F5", .5), (4.5, "A5", .5), (5, "C6", .75), (5.75, "A5", .25), (6, "G5", 1), (7, "E5", 1),
        (8, "D5", .5), (8.5, "G5", .5), (9, "B5", .5), (9.5, "D6", .5), (10, "C6", .5), (10.5, "B5", .5), (11, "G5", 1),
        (12, "C6", .5), (12.5, "G5", .5), (13, "E5", .5), (13.5, "G5", .5), (14, "C6", 1.5),
        (16, "A5", .5), (16.5, "B5", .5), (17, "C6", .5), (17.5, "E6", 1), (18.5, "C6", .5), (19, "A5", 1),
        (20, "F5", .5), (20.5, "G5", .5), (21, "A5", .5), (21.5, "C6", 1), (22.5, "A5", .5), (23, "F5", 1),
        (24, "G5", .5), (24.5, "B5", .5), (25, "D6", .5), (25.5, "F6", .5), (26, "E6", .5), (26.5, "D6", .5), (27, "B5", 1),
        (28, "C6", .25), (28.25, "D6", .25), (28.5, "E6", .5), (29, "G6", 1), (30, "C6", .5),
    ]
    for b, n, d in lead:
        L = d * m.beat * 0.92
        m.add(square(hz(n), L, 0.25, vib=0.004) * gate(L), b, 0.32, 0.1)
        m.add(square(hz(n), L, 0.125) * gate(L), b + 0.25, 0.07, -0.5)  # echo
    roots = ["C3", "F2", "G2", "C3", "A2", "F2", "G2", "C3"]
    arps = [["C5", "E5", "G5"], ["F4", "A4", "C5"], ["G4", "B4", "D5"], ["C5", "E5", "G5"],
            ["A4", "C5", "E5"], ["F4", "A4", "C5"], ["G4", "B4", "F5"], ["C5", "E5", "G5"]]
    for bar in range(8):
        b = bar * 4
        for k in range(8):  # octave-bouncing triangle bass
            f = hz(roots[bar]) * (2 if k % 2 else 1)
            L = 0.5 * m.beat * 0.8
            m.add(triangle(f, L) * gate(L), b + k * 0.5, 0.42)
        for k in range(16):  # fast quiet arpeggio
            n = arps[bar][k % 3]
            L = 0.25 * m.beat * 0.7
            m.add(square(hz(n), L, 0.5) * gate(L), b + k * 0.25, 0.06, -0.3)
        for k in (0, 2):
            m.add(noise(0.08, k + bar) * adsr(0.08, 0.001, 0.02), b + k, 0.35)  # kick-ish thump
            m.add(lowpass(noise(0.12, 50 + bar), 900)[: int(0.12 * SR)] * adsr(0.12, 0.001, 0.04) * 6, b + k, 0.25)
        for k in (1, 3):
            m.add(noise(0.12, 9 + k + bar) * adsr(0.12, 0.001, 0.05), b + k, 0.18)  # snare
        for k in range(8):
            m.add(np.diff(noise(0.03, 99 + k), prepend=0) * adsr(0.03, 0.001, 0.008), b + k * 0.5 + 0.5, 0.05, 0.4)
    # "coin!" blips at the ends of bars 4 and 8
    for b in (15, 31):
        m.add(square(hz("B5"), 0.07, 0.5) * gate(0.07), b, 0.22)
        m.add(square(hz("E6"), 0.35, 0.5) * adsr(0.35, 0.002, 0.15), b + 0.07 / m.beat, 0.22)
    m.save(out, 1.0)


# ---------------------------------------------------------------- steelpan
def pan_note(f, length=0.9):
    t = t_of(length)
    tone = (np.sin(phase(f, t)) * np.exp(-t / 0.45)
            + 0.5 * np.sin(phase(2.01 * f, t)) * np.exp(-t / 0.25)
            + 0.25 * np.sin(phase(3.02 * f, t)) * np.exp(-t / 0.12)
            + 0.12 * np.sin(phase(4.1 * f, t)) * np.exp(-t / 0.06))
    return tone * np.minimum(t / 0.006, 1)


def steelpan(out):
    m = Mix(112)
    mel = [
        (0, "G5"), (.5, "E5"), (1, "G5"), (1.75, "A5"), (2.5, "G5"), (3, "E5"), (3.5, "C5"),
        (4, "D5"), (4.5, "F5"), (5, "A5"), (5.75, "G5"), (6.5, "F5"), (7, "D5"),
        (8, "B4"), (8.5, "D5"), (9, "G5"), (9.75, "F5"), (10.5, "D5"), (11, "B4"), (11.5, "D5"),
        (12, "E5"), (12.5, "G5"), (13, "C6"), (13.75, "G5"), (14.5, "E5"), (15, "G5"),
        (16, "A5"), (16.5, "G5"), (17, "E5"), (17.75, "G5"), (18.5, "A5"), (19, "C6"),
        (20, "A5"), (20.5, "F5"), (21, "C5"), (21.75, "F5"), (22.5, "A5"), (23, "G5"),
        (24, "G5"), (24.5, "B5"), (25, "D6"), (25.75, "C6"), (26.5, "B5"), (27, "G5"), (27.5, "F5"),
        (28, "E5"), (28.5, "G5"), (29, "C6"), (29.75, "E6"), (30.5, "D6"), (31, "C6"),
    ]
    for b, n in mel:
        m.add(pan_note(hz(n)), b, 0.45, 0.15)
        m.add(pan_note(hz(n)), b + 0.01, 0.2, -0.15)  # double strike shimmer
    chords = [("C3", ["C5", "E5", "G5"]), ("F2", ["C5", "F5", "A5"]), ("G2", ["B4", "D5", "G5"]), ("C3", ["C5", "E5", "G5"]),
              ("A2", ["C5", "E5", "A5"]), ("F2", ["C5", "F5", "A5"]), ("G2", ["B4", "D5", "F5"]), ("C3", ["C5", "E5", "G5"])]
    for bar, (root, tones) in enumerate(chords):
        b = bar * 4
        for off, mult in ((0, 1), (1.5, 1), (2, 1.5), (3, 2), (3.5, 1.5)):  # calypso bass
            L = 0.4
            t = t_of(L)
            m.add(np.sin(phase(hz(root) * mult, t)) * adsr(L, 0.004, 0.15), b + off, 0.6)
        for off in (0.5, 1.5, 2.5, 3.5):  # offbeat pan comping
            for n in tones:
                m.add(pan_note(hz(n) / 2, 0.3), b + off, 0.07, -0.35)
        for k in range(8):  # shaker
            m.add(np.diff(noise(0.06, bar * 8 + k), prepend=0) * adsr(0.06, 0.012, 0.02), b + k * 0.5, 0.06 if k % 2 else 0.035, 0.45)
        for off in (0, 1.5, 2.5):  # bongo pattern
            t = t_of(0.12)
            f = 320 if off else 220
            m.add(np.sin(phase(f * (1 + 0.5 * np.exp(-t / 0.01)), t)) * np.exp(-t / 0.05), b + off, 0.22, -0.2)
    # A cheeky whistle "toot-toot" at the end of bars 4 and 8
    for b in (15.5, 31.5):
        for k, n in enumerate(("G6", "C7")):
            L = 0.11
            t = t_of(L)
            m.add(np.sin(phase(hz(n), t, 0.01, 9)) * gate(L, 0.01, 0.03), b + k * 0.25, 0.12)
    m.save(out, 1.1)


# ---------------------------------------------------------------- polka
def kazoo(f, length):
    buzz = saw(f, length, vib=0.012, rate=5.5)
    buzz = buzz + 0.6 * np.tanh(4 * buzz)  # extra rasp
    t = t_of(length)
    formant = np.sin(phase(1100, t)) * 0.15
    return (lowpass(buzz, 2600) + formant * buzz) * gate(length, 0.02, 0.04)


def tuba(f, length):
    t = t_of(length)
    tone = np.sin(phase(f, t)) + 0.5 * np.sin(phase(2 * f, t)) + 0.25 * np.sin(phase(3 * f, t))
    return np.tanh(1.5 * tone) * gate(length, 0.015, 0.05)


def polka(out):
    m = Mix(168)
    mel = [
        (0, "G4", .5), (.5, "C5", .5), (1, "E5", .5), (1.5, "G5", .5), (2, "E5", 1), (3, "C5", 1),
        (4, "D5", .5), (4.5, "F5", .5), (5, "A5", .5), (5.5, "F5", .5), (6, "D5", 1), (7, "B4", 1),
        (8, "G4", .5), (8.5, "B4", .5), (9, "D5", .5), (9.5, "F5", .5), (10, "E5", .5), (10.5, "D5", .5), (11, "B4", 1),
        (12, "C5", .5), (12.5, "E5", .5), (13, "G5", 1), (14, "C6", 1),
        (16, "A5", .5), (16.5, "G5", .5), (17, "F5", .5), (17.5, "E5", .5), (18, "F5", .5), (18.5, "G5", .5), (19, "A5", 1),
        (20, "G5", .5), (20.5, "F5", .5), (21, "E5", .5), (21.5, "D5", .5), (22, "E5", .5), (22.5, "F5", .5), (23, "G5", 1),
        (24, "F5", .5), (24.5, "E5", .5), (25, "D5", .5), (25.5, "C5", .5), (26, "B4", .5), (26.5, "C5", .5), (27, "D5", 1),
        (28, "E5", .5), (28.5, "G5", .5), (29, "C6", 1), (30, "C5", 1),
    ]
    for b, n, d in mel:
        L = d * m.beat * 0.9
        m.add(kazoo(hz(n), L), b, 0.3, 0.1)
    chords = [("C2", "G2", ["E4", "G4", "C5"]), ("F2", "C2", ["F4", "A4", "C5"]), ("G2", "D2", ["F4", "G4", "B4"]), ("C2", "G2", ["E4", "G4", "C5"]),
              ("F2", "C2", ["F4", "A4", "C5"]), ("C2", "G2", ["E4", "G4", "C5"]), ("G2", "D2", ["F4", "G4", "B4"]), ("C2", "G2", ["E4", "G4", "C5"])]
    for bar, (root, fifth, tones) in enumerate(chords):
        b = bar * 4
        for k, n in enumerate((root, fifth)):  # oom ... oom
            m.add(tuba(hz(n), 0.8 * m.beat), b + 2 * k, 0.55)
        for off in (1, 3):  # pah!
            L = 0.45 * m.beat
            m.add(sum(square(hz(n), L, 0.5) for n in tones) / 3 * adsr(L, 0.003, 0.06), b + off, 0.2, -0.3)
            m.add(noise(0.1, bar * 4 + off) * adsr(0.1, 0.001, 0.03), b + off, 0.08, 0.3)  # snare chick
        m.add(lowpass(noise(0.2, 300 + bar), 150)[: int(0.2 * SR)] * adsr(0.2, 0.002, 0.08) * 12, b, 0.35)  # bass drum
    # Bike horn "honk honk!" in bar 4 and 8
    for b in (15, 31):
        for k in range(2):
            L = 0.16
            h = saw(hz("Eb4"), L, 0.0) + saw(hz("Ab4"), L, 0.0)
            m.add(np.tanh(2.5 * lowpass(h, 1800)) * gate(L, 0.005, 0.03), b + k * 0.5, 0.35, 0.25)
    m.save(out, 1.0)


if __name__ == "__main__":
    {"chiptune": chiptune, "steelpan": steelpan, "polka": polka}[sys.argv[1]](sys.argv[2])
