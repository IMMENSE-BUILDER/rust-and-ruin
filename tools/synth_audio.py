"""Synthesizes the shotgun, armor, dodge, special-infected and threat-music audio.

Usage: python3 tools/synth_audio.py   (needs numpy, scipy and ffmpeg)
"""
import pathlib
import subprocess

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

RATE = 22050
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "audio"
rng = np.random.default_rng(11)


def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def noise(seconds):
    return rng.uniform(-1, 1, len(t(seconds)))


def band(x, low, high):
    return sosfilt(butter(2, [low, high], "band", fs=RATE, output="sos"), x)


def low(x, cutoff):
    return sosfilt(butter(2, cutoff, "low", fs=RATE, output="sos"), x)


def tone(freq, seconds=None):
    """Sine whose frequency may be an array (one value per sample)."""
    if seconds is not None:
        freq = np.full(len(t(seconds)), float(freq))
    return np.sin(2 * np.pi * np.cumsum(freq) / RATE)


def saw(freq):
    phase = np.cumsum(freq) / RATE
    return 2 * (phase % 1.0) - 1


def swell(seconds, attack, release):
    x = t(seconds)
    return np.clip(x / attack, 0, 1) * np.clip((seconds - x) / release, 0, 1)


def save(name, x, peak=0.85):
    x = np.tanh(x / np.max(np.abs(x)) * 1.2)
    x = x / np.max(np.abs(x)) * peak
    wavfile.write(OUT / f"sfx_{name}.wav", RATE, (x * 32767).astype(np.int16))


def growl(seconds, start, end, rough, formant):
    """Voiced creature call: a rough gliding saw through two formant bands."""
    x = t(seconds)
    freq = np.linspace(start, end, len(x)) * (1 + 0.05 * low(noise(seconds), 30) * 20)
    voice = saw(freq) * (1 + 0.7 * np.sin(2 * np.pi * rough * x)) + 0.35 * noise(seconds)
    return (band(voice, formant * 0.7, formant * 1.3) + 0.6 * band(voice, formant * 2, formant * 3)
            + 0.5 * low(voice, start * 2)) * swell(seconds, 0.05, seconds * 0.6)


def effects():
    x = t(0.55)
    save("shotgun_shot", 1.3 * low(noise(0.55), 1800) * np.exp(-x * 11) + 0.6 * noise(0.55) * np.exp(-x * 60)
         + 1.1 * tone(40 + 110 * np.exp(-x * 28)) * np.exp(-x * 12))

    x = t(0.6)
    ring = sum(tone(f, 0.6) * np.exp(-x * d) for f, d in [(1870, 9), (2790, 12), (4130, 16), (5210, 22)])
    save("armor_break", 0.45 * ring + 1.2 * band(noise(0.6), 1500, 7000) * np.exp(-x * 26)
         + 0.9 * tone(60 + 140 * np.exp(-x * 30)) * np.exp(-x * 14))

    x = t(0.2)
    save("armor_block", low(noise(0.2), 700) * np.exp(-x * 40) + 0.8 * tone(170, 0.2) * np.exp(-x * 30)
         + 0.12 * tone(910, 0.2) * np.exp(-x * 35), 0.7)

    x = t(0.18)
    save("crit", tone(1500 + 900 * x / 0.18) * np.exp(-x * 24) + 0.5 * band(noise(0.18), 2500, 8000) * np.exp(-x * 70), 0.6)

    x = t(0.7)
    save("perfect_dodge", band(noise(0.7), 500, 5000) * swell(0.7, 0.18, 0.45) * 0.8
         + 0.5 * (tone(880, 0.7) + tone(1318, 0.7)) * np.exp(-x * 6), 0.7)

    x = t(0.9)
    beat = lambda at: tone(48 + 30 * np.exp(-np.clip(x - at, 0, None) * 30)) * np.exp(-np.clip(x - at, 0, None) * 14) * (x >= at)
    save("heartbeat", beat(0.0) + 0.7 * beat(0.22), 0.8)


def calls():
    x = t(0.55)
    save("call_runner", growl(0.55, 420, 760, 38, 1500) + 0.4 * tone(np.linspace(900, 1700, len(x))) * swell(0.55, 0.04, 0.3))
    save("call_brute", growl(0.95, 95, 62, 17, 380))
    x = t(0.8)
    bubbles = tone(260 + 180 * np.abs(np.sin(2 * np.pi * 9 * x))) * (np.sin(2 * np.pi * 9 * x) > -0.2)
    save("call_spitter", 0.7 * low(bubbles, 1500) * swell(0.8, 0.05, 0.4) + band(noise(0.8), 2500, 6000) * swell(0.8, 0.4, 0.3) * 0.7)
    x = t(1.0)
    save("call_bloater", growl(1.0, 80, 115, 6, 260) + 0.6 * low(tone(110 + 60 * np.sin(2 * np.pi * 5 * x) ** 2), 400) * swell(1.0, 0.2, 0.5))
    x = t(1.1)
    metal = sum(tone(f, 1.1) for f in (233, 311, 419, 587)) * np.exp(-x * 4)
    save("call_juggernaut", growl(1.1, 70, 48, 11, 300) + 0.18 * metal)
    save("call_crusher", growl(0.9, 140, 210, 26, 620))


def music_layers():
    """Two loops matching music_survival.ogg: 96 BPM in F, first beat at 0.50 s, 30.72 s."""
    seconds, beat, first_beat = 30.72, 60 / 96, 0.50
    size = int(round(RATE * seconds))

    def add(track, sample, at):
        start = int(round(at * RATE)) % size
        idx = (start + np.arange(len(sample))) % size
        track[idx] += sample

    x = t(0.4)
    tom = tone(62 + 70 * np.exp(-x * 26)) * np.exp(-x * 11)
    rim = band(noise(0.12), 1200, 5000) * np.exp(-t(0.12) * 45)
    drums = np.zeros(size)
    for bar in range(12):
        pattern = [0, 0.75, 1.5, 2, 2.75, 3.5] if bar % 4 != 3 else [0, 0.75, 1.5, 2, 2.5, 3, 3.25, 3.5, 3.75]
        for i, b in enumerate(pattern):
            add(drums, tom * (1.0 if b in (0, 2) else 0.65), first_beat + (bar * 4 + b) * beat)
        for eighth in range(8):
            add(drums, rim * (0.16 if eighth % 2 else 0.3), first_beat + (bar * 4 + eighth * 0.5) * beat)

    x = np.arange(size) / RATE
    cycles = lambda f: round(f * seconds) / seconds
    drone = sum(np.sin(2 * np.pi * cycles(f) * x) * g for f, g in [(43.65, 1.0), (87.31, 0.8), (87.7, 0.5), (92.5, 0.25), (130.8, 0.2)])
    drone *= 0.65 + 0.35 * np.sin(2 * np.pi * x * cycles(1 / (beat * 8)) - np.pi / 2)
    pulse = (1 - (x / (beat / 2)) % 1.0) ** 2
    drone += 0.35 * np.sign(np.sin(2 * np.pi * cycles(87.31) * x)) * pulse

    for name, track in (("drums", drums), ("dread", drone)):
        track = track / np.max(np.abs(track)) * 0.8
        wav = OUT / f"{name}.tmp.wav"
        wavfile.write(wav, RATE, (track * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "3",
                        str(OUT / f"music_threat_{name}.ogg")], check=True)
        wav.unlink()


if __name__ == "__main__":
    effects()
    calls()
    music_layers()
