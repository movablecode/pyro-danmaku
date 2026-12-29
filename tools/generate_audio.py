#!/usr/bin/env python3
"""Generate synthesized retro arcade SFX & seamless loop BGM (WAV + Opus).

Outputs:
  assets/audio/src/*.wav   (48 kHz mono PCM16 originals)
  assets/audio/*.opus      (encoded via ffmpeg libopus)
"""

import math
import os
import random
import struct
import subprocess
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_DIR = os.path.join(ROOT, "assets", "audio", "src")
OUT_DIR = os.path.join(ROOT, "assets", "audio")
SR = 48000


def write_wav(path: str, samples):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        frames = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s))
            frames.extend(struct.pack("<h", int(v * 32767)))
        wf.writeframes(bytes(frames))


def encode_opus(wav_path: str, opus_path: str, bitrate: str):
    cmd = [
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-i", wav_path,
        "-c:a", "libopus", "-b:a", bitrate,
        "-application", "audio", "-vbr", "on",
        "-ac", "1", "-ar", str(SR),
        opus_path,
    ]
    subprocess.run(cmd, check=True)


def square(phase: float, duty: float = 0.5) -> float:
    return 1.0 if (phase % 1.0) < duty else -1.0


def tri(phase: float) -> float:
    p = phase % 1.0
    return 4.0 * p - 1.0 if p < 0.5 else 3.0 - 4.0 * p


def gen_shot():
    dur = 0.085
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        u = i / n
        freq = 1280.0 * (0.28 ** u)
        phase += freq / SR
        env = (1.0 - u) ** 1.6
        out.append(0.45 * env * square(phase, 0.35))
    return out


def gen_hit():
    dur = 0.06
    n = int(SR * dur)
    out = []
    rng = random.Random(101)
    phase = 0.0
    for i in range(n):
        u = i / n
        freq = 780.0 - 320.0 * u
        phase += freq / SR
        env = (1.0 - u) ** 2.2
        noise = (rng.random() * 2.0 - 1.0) * 0.35
        out.append(0.48 * env * (0.65 * square(phase, 0.5) + noise))
    return out


def gen_explosion():
    dur = 0.42
    n = int(SR * dur)
    out = []
    rng = random.Random(202)
    lp = 0.0
    phase = 0.0
    for i in range(n):
        u = i / n
        env = (1.0 - u) ** 1.9
        raw = rng.random() * 2.0 - 1.0
        alpha = 0.35 * (1.0 - 0.78 * u)
        lp = lp + alpha * (raw - lp)
        sub_f = 135.0 * (0.32 ** u)
        phase += sub_f / SR
        sub = math.sin(2.0 * math.pi * phase) * 0.55
        out.append(0.85 * env * (lp * 1.4 + sub))
    return out


def gen_pickup():
    notes = [587.33, 783.99, 1046.50, 1318.51]  # D5 G5 C6 E6
    dur = 0.24
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        u = i / n
        idx = min(len(notes) - 1, int(u * len(notes)))
        phase += notes[idx] / SR
        local_u = (u * len(notes)) - idx
        env = min(1.0, local_u * 8.0) * ((1.0 - u) ** 0.75)
        out.append(0.42 * env * (0.65 * math.sin(2.0 * math.pi * phase) + 0.35 * tri(phase)))
    return out


def gen_bomb():
    dur = 0.65
    n = int(SR * dur)
    out = []
    rng = random.Random(303)
    lp = 0.0
    p1 = 0.0
    for i in range(n):
        u = i / n
        env = min(1.0, u * 18.0) * ((1.0 - u) ** 1.4)
        f = 240.0 * (0.18 ** u)
        p1 += f / SR
        raw = rng.random() * 2.0 - 1.0
        lp = lp + (0.28 * (1.0 - 0.65 * u)) * (raw - lp)
        out.append(0.88 * env * (0.55 * math.sin(2.0 * math.pi * p1) + 0.75 * lp))
    return out


def gen_player_hit():
    dur = 0.35
    n = int(SR * dur)
    out = []
    rng = random.Random(404)
    phase = 0.0
    for i in range(n):
        u = i / n
        f = 520.0 * (0.20 ** u) + math.sin(u * 40.0) * 35.0
        phase += f / SR
        env = (1.0 - u) ** 1.5
        nz = (rng.random() * 2.0 - 1.0) * 0.25
        out.append(0.70 * env * (0.7 * square(phase, 0.4) + nz))
    return out


def gen_boss():
    # Dramatic two-pulse warning horn (low saw/square fifth chord)
    dur = 1.10
    n = int(SR * dur)
    out = []
    p1, p2 = 0.0, 0.0
    for i in range(n):
        t = i / SR
        u = i / n
        pulse = 0.55 + 0.45 * math.sin(2.0 * math.pi * 4.5 * t)
        env = min(1.0, u * 12.0) * ((1.0 - u) ** 0.7) * pulse
        p1 += 110.0 / SR
        p2 += 164.81 / SR  # E3 fifth
        val = 0.55 * square(p1, 0.25) + 0.45 * square(p2, 0.35)
        out.append(0.55 * env * val)
    return out


def gen_bgm_stage1():
    # Seamless 16-beat loop at 140 BPM (~6.857s)
    bpm = 140.0
    beat_sec = 60.0 / bpm
    beats = 16
    dur = beats * beat_sec
    n = int(SR * dur)
    out = [0.0] * n
    rng = random.Random(505)

    # Minor driving bassline (A minor progression: Am - F - C - G)
    bass_notes = [110.0, 110.0, 87.31, 87.31, 130.81, 130.81, 98.0, 98.0]
    arp_seqs = [
        [440.0, 523.25, 659.25, 523.25],
        [349.23, 440.0, 523.25, 440.0],
        [523.25, 659.25, 783.99, 659.25],
        [392.0, 493.88, 587.33, 493.88],
    ]

    b_phase = 0.0
    a_phase = 0.0
    k_phase = 0.0
    for i in range(n):
        t = i / SR
        beat_pos = t / beat_sec
        step16 = int(beat_pos * 4.0)  # 16th-note index (0..63)
        bar = (step16 // 16) % 4
        sub_b = (beat_pos * 2.0) % 1.0  # 8th note position

        # Bass (8th notes)
        b_freq = bass_notes[(step16 // 8) % len(bass_notes)]
        b_phase += b_freq / SR
        b_env = (1.0 - sub_b) ** 1.3
        bass = 0.24 * b_env * tri(b_phase)

        # Arpeggio (16th notes)
        seq = arp_seqs[bar]
        a_freq = seq[step16 % 4]
        a_phase += a_freq / SR
        sub_a = (beat_pos * 4.0) % 1.0
        a_env = (1.0 - sub_a) ** 1.8
        arp = 0.14 * a_env * square(a_phase, 0.25)

        # Kick on every beat
        sub_k = beat_pos % 1.0
        if sub_k < 0.22:
            ku = sub_k / 0.22
            k_phase += (145.0 * (0.28 ** ku)) / SR
            kick = 0.34 * ((1.0 - ku) ** 2.0) * math.sin(2.0 * math.pi * k_phase)
        else:
            k_phase = 0.0
            kick = 0.0

        # Hi-hat on off-beats
        hat = 0.0
        if sub_k >= 0.5 and sub_k < 0.60:
            hu = (sub_k - 0.5) / 0.10
            hat = 0.07 * ((1.0 - hu) ** 2.5) * (rng.random() * 2.0 - 1.0)

        out[i] = max(-0.98, min(0.98, bass + arp + kick + hat))

    # Micro fade on loop edges (4ms) to guarantee zero click on wrap
    fade_n = int(SR * 0.004)
    for i in range(fade_n):
        g = i / fade_n
        out[i] *= g
        out[n - 1 - i] *= g
    return out


ASSETS = [
    ("shot", gen_shot, "24k"),
    ("hit", gen_hit, "24k"),
    ("explosion", gen_explosion, "24k"),
    ("pickup", gen_pickup, "24k"),
    ("bomb", gen_bomb, "24k"),
    ("player_hit", gen_player_hit, "24k"),
    ("boss", gen_boss, "32k"),
    ("bgm_stage1", gen_bgm_stage1, "32k"),
]


def main():
    os.makedirs(SRC_DIR, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, fn, br in ASSETS:
        wav_p = os.path.join(SRC_DIR, f"{name}.wav")
        opus_p = os.path.join(OUT_DIR, f"{name}.opus")
        samples = fn()
        write_wav(wav_p, samples)
        encode_opus(wav_p, opus_p, br)
        print(f"OK {name:12s} wav={os.path.getsize(wav_p):7d}B  opus={os.path.getsize(opus_p):6d}B ({br})")


if __name__ == "__main__":
    main()
