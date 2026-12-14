"""Synthesizes a short, bouncy, seamlessly looping kids' tune -> loading_jingle.wav.

8 bars of 4/4 at 132 BPM (~14.5 s): marimba melody, oom-pah plucked bass and
chord stabs, soft kick / hi-hat / woodblock, plus two cartoon slide-whistles.
Anything that rings past the end is wrapped onto the start so the loop has no seam.
"""
import sys
import wave
import numpy as np

SR = 44100
BPM = 132
BEAT = 60 / BPM
BEATS = 32
N = int(round(BEATS * BEAT * SR))
rng = np.random.default_rng(7)

left = np.zeros(N)
right = np.zeros(N)


def midi(name):
    names = {"C": 0, "C#": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "Ab": 8, "A": 9, "Bb": 10, "B": 11}
    return 12 * (int(name[-1]) + 1) + names[name[:-1]]


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def add(sig, beat, gain=1.0, pan=0.0):
    """Mixes `sig` in at `beat`, wrapping any overflow to the loop start."""
    start = int(round(beat * BEAT * SR)) % N
    idx = (start + np.arange(len(sig))) % N
    np.add.at(left, idx, sig * gain * (1 - pan) / 2 * 2 ** 0.5)
    np.add.at(right, idx, sig * gain * (1 + pan) / 2 * 2 ** 0.5)


def env(length, attack=0.004, decay=0.35):
    t = np.arange(int(length * SR)) / SR
    return np.minimum(t / attack, 1) * np.exp(-t / decay)


def marimba(f, length=0.9):
    t = np.arange(int(length * SR)) / SR
    tone = (np.sin(2 * np.pi * f * t) * np.exp(-t / 0.32)
            + 0.30 * np.sin(2 * np.pi * 4 * f * t) * np.exp(-t / 0.05)
            + 0.12 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-t / 0.12))
    return tone * np.minimum(t / 0.003, 1)


def pluck(f, length=0.35):
    t = np.arange(int(length * SR)) / SR
    tone = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t) + 0.1 * np.sin(2 * np.pi * 3 * f * t)
    return tone * env(length, 0.003, 0.12)


def stab(freqs, length=0.18):
    t = np.arange(int(length * SR)) / SR
    tone = sum(np.tanh(2.2 * np.sin(2 * np.pi * f * t)) for f in freqs) / len(freqs)
    return tone * env(length, 0.002, 0.05)


def kick():
    t = np.arange(int(0.18 * SR)) / SR
    f = 110 * np.exp(-t / 0.03) + 45
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.06)


def hat():
    n = rng.standard_normal(int(0.05 * SR))
    n = np.diff(n, prepend=0)  # crude high-pass
    return n * env(0.05, 0.001, 0.012)


def woodblock():
    t = np.arange(int(0.08 * SR)) / SR
    return np.sin(2 * np.pi * 1250 * t) * np.exp(-t / 0.018)


def slide_whistle(f0, f1, length):
    """A cartoon slide whistle: glides f0 -> f1 with a wobbly vibrato."""
    t = np.arange(int(length * SR)) / SR
    glide = f0 * (f1 / f0) ** (t / length) * (1 + 0.025 * np.sin(2 * np.pi * 7 * t))
    tone = np.sin(2 * np.pi * np.cumsum(glide) / SR) + 0.08 * np.sin(4 * np.pi * np.cumsum(glide) / SR)
    fade = np.minimum(np.minimum(t / 0.03, 1), np.minimum((length - t) / 0.06, 1))
    return tone * fade


melody = [
    (0, "E5"), (0.5, "G5"), (1, "C6"), (1.5, "G5"), (2, "A5"), (2.5, "G5"), (3, "E5"),
    (4, "F5"), (4.5, "A5"), (5, "C6"), (5.5, "A5"), (6, "G5"), (6.75, "F5"), (7, "E5"),
    (8, "D5"), (8.5, "G5"), (9, "B5"), (9.5, "D6"), (10, "C6"), (10.5, "B5"), (11, "A5"), (11.5, "G5"),
    (12, "C6"), (12.75, "G5"), (13, "E5"), (13.5, "C5"),
    (16, "A5"), (16.5, "C6"), (17, "E6"), (17.5, "C6"), (18, "B5"), (18.5, "A5"), (19, "E5"),
    (20, "F5"), (20.5, "A5"), (21, "C6"), (21.5, "F6"), (22, "E6"), (22.5, "D6"), (23, "C6"),
    (24, "B5"), (24.5, "D6"), (25, "F6"), (25.5, "D6"), (26, "B5"), (26.25, "C6"), (26.5, "D6"), (27, "G5"),
    (28, "C6"), (28.5, "E6"), (29, "G6"), (29.5, "E6"), (30, "C6"),
]
for beat, note in melody:
    add(marimba(hz(midi(note))), beat, 0.55, pan=0.15)
    add(marimba(hz(midi(note))), beat + 0.75, 0.10, pan=-0.4)  # tiny echo

# (root, fifth, chord tones) per bar
chords = [
    ("C3", "G2", ["C4", "E4", "G4"]), ("F2", "C3", ["F4", "A4", "C5"]),
    ("G2", "D3", ["G3", "B3", "D4"]), ("C3", "G2", ["C4", "E4", "G4"]),
    ("A2", "E3", ["A3", "C4", "E4"]), ("F2", "C3", ["F4", "A4", "C5"]),
    ("G2", "D3", ["G3", "B3", "F4"]), ("C3", "G2", ["C4", "E4", "G4"]),
]
for bar, (root, fifth, tones) in enumerate(chords):
    b = bar * 4
    add(pluck(hz(midi(root))), b, 0.55)
    add(pluck(hz(midi(fifth))), b + 2, 0.5)
    chord = stab([hz(midi(n)) for n in tones])
    add(chord, b + 1, 0.16, pan=-0.3)
    add(chord, b + 3, 0.16, pan=-0.3)
    add(kick(), b, 0.5)
    add(kick(), b + 2, 0.4)
    for off in (0.5, 1.5, 2.5, 3.5):
        add(hat(), b + off, 0.05, pan=0.4)
    if bar % 2 == 1:
        add(woodblock(), b + 3.5, 0.18, pan=-0.5)

# The funny bits: "wheee!" up at the end of bar 4, "wheee-ooo" at the end of bar 8.
add(slide_whistle(hz(midi("C5")), hz(midi("C6")), 1.6 * BEAT), 14.2, 0.22, pan=0.2)
add(slide_whistle(hz(midi("G5")), hz(midi("E6")), 0.8 * BEAT), 30.9, 0.2, pan=-0.2)
add(slide_whistle(hz(midi("E6")), hz(midi("C5")), 1.1 * BEAT), 31.7, 0.2, pan=0.2)

stereo = np.stack([left, right], axis=1)
stereo = np.tanh(stereo * 1.2) / np.tanh(1.2)  # gentle glue / soft clip
stereo *= 0.14 / np.sqrt((stereo ** 2).mean())  # match Musicgame1's loudness (RMS ~0.146)
stereo = np.clip(stereo, -0.95, 0.95)

out = sys.argv[1] if len(sys.argv) > 1 else "loading_jingle.wav"
with wave.open(out, "wb") as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((stereo * 32767).astype(np.int16).tobytes())
print(f"{out}: {N / SR:.2f}s, peak {abs(stereo).max():.2f}")
