#!/usr/bin/env python3
"""
DARK DESIRE — Original Procedural WAV Audio Generator
Generates dark-fantasy anime BGM loops and crisp combat/UI SFX as 16-bit PCM WAV files.
"""

import math
import os
import random
import struct
import wave

OUT_ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")
SR = 22050


def write_wav(path, samples):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        clamped = [max(-32767, min(32767, int(s * 32767.0))) for s in samples]
        wf.writeframes(struct.pack("<" + "h" * len(clamped), *clamped))


def synth_note(freq, dur, wave_type="saw", amp=0.25):
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.02) * math.exp(-3.0 * t / max(dur, 0.05))
        if wave_type == "sine":
            v = math.sin(2 * math.pi * freq * t)
        elif wave_type == "pad":
            v = 0.6 * math.sin(2 * math.pi * freq * t) + 0.4 * math.sin(2 * math.pi * freq * 1.5 * t)
        else:
            # Softened harmonic saw
            v = 0.55 * math.sin(2 * math.pi * freq * t) + 0.25 * math.sin(4 * math.pi * freq * t) + 0.12 * math.sin(6 * math.pi * freq * t)
        out.append(v * env * amp)
    return out


def make_bgm(path, chord_roots, tempo_bpm, wave_type, bass_drive=True):
    beat = 60.0 / tempo_bpm
    bar = beat * 4.0
    total_samples = int(SR * bar * len(chord_roots))
    buf = [0.0] * total_samples
    minor_arp = [0, 3, 7, 12, 7, 3, 10, 7]

    for b_idx, root_hz in enumerate(chord_roots):
        bar_start = int(b_idx * bar * SR)
        # Pad root + fifth
        pad = synth_note(root_hz * 0.5, bar, "pad", 0.22)
        for i, v in enumerate(pad):
            if bar_start + i < total_samples:
                buf[bar_start + i] += v
        # Arpeggio
        step_dur = beat * 0.5
        for step in range(8):
            st_off = bar_start + int(step * step_dur * SR)
            freq = root_hz * (2.0 ** (minor_arp[step % len(minor_arp)] / 12.0))
            note = synth_note(freq, step_dur * 0.95, wave_type, 0.16)
            for i, v in enumerate(note):
                if st_off + i < total_samples:
                    buf[st_off + i] += v
        # Percussion pulse on beat
        if bass_drive:
            for k in range(4):
                k_off = bar_start + int(k * beat * SR)
                kick_len = int(0.14 * SR)
                for i in range(kick_len):
                    if k_off + i < total_samples:
                        t = i / SR
                        f = 110.0 * math.exp(-18.0 * t) + 42.0
                        buf[k_off + i] += math.sin(2 * math.pi * f * t) * math.exp(-14.0 * t) * 0.26

    # Smooth loop ends
    fade = int(0.05 * SR)
    for i in range(fade):
        buf[i] *= i / fade
        buf[-(i + 1)] *= i / fade
    write_wav(path, buf)


def make_sfx():
    rng = random.Random(42)
    # 1. Light slash
    n = int(SR * 0.18)
    write_wav(os.path.join(OUT_ROOT, "sfx", "slash_light.wav"), [
        ((rng.random() * 2 - 1) * 0.4 + math.sin(2 * math.pi * (620 - 380 * (i / n)) * (i / SR)) * 0.35) * math.exp(-12.0 * (i / SR))
        for i in range(n)
    ])
    # 2. Heavy slash
    n = int(SR * 0.32)
    write_wav(os.path.join(OUT_ROOT, "sfx", "slash_heavy.wav"), [
        ((rng.random() * 2 - 1) * 0.45 + math.sin(2 * math.pi * (340 - 220 * (i / n)) * (i / SR)) * 0.5) * math.exp(-8.0 * (i / SR))
        for i in range(n)
    ])
    # 3. Impact hit
    n = int(SR * 0.20)
    write_wav(os.path.join(OUT_ROOT, "sfx", "hit_impact.wav"), [
        (math.sin(2 * math.pi * (160 * math.exp(-10 * (i / SR))) * (i / SR)) * 0.65 + (rng.random() * 2 - 1) * 0.3) * math.exp(-16.0 * (i / SR))
        for i in range(n)
    ])
    # 4. Parry clang
    n = int(SR * 0.38)
    write_wav(os.path.join(OUT_ROOT, "sfx", "parry_clang.wav"), [
        (math.sin(2 * math.pi * 1320 * (i / SR)) * 0.4 + math.sin(2 * math.pi * 1980 * (i / SR)) * 0.3 + math.sin(2 * math.pi * 2640 * (i / SR)) * 0.2) * math.exp(-9.0 * (i / SR))
        for i in range(n)
    ])
    # 5. Dodge whoosh
    n = int(SR * 0.22)
    write_wav(os.path.join(OUT_ROOT, "sfx", "dodge_whoosh.wav"), [
        (rng.random() * 2 - 1) * 0.45 * math.sin(math.pi * (i / n)) * math.exp(-4.0 * (i / SR))
        for i in range(n)
    ])
    # 6. Magic cast
    n = int(SR * 0.45)
    write_wav(os.path.join(OUT_ROOT, "sfx", "magic_cast.wav"), [
        (math.sin(2 * math.pi * (440 + 480 * (i / n)) * (i / SR)) * 0.35 + math.sin(2 * math.pi * (660 + 720 * (i / n)) * (i / SR)) * 0.25) * math.sin(math.pi * (i / n))
        for i in range(n)
    ])
    # 7. Ultimate burst
    n = int(SR * 0.75)
    write_wav(os.path.join(OUT_ROOT, "sfx", "ultimate_burst.wav"), [
        (math.sin(2 * math.pi * (220 + 660 * (i / n)) * (i / SR)) * 0.4 + math.sin(2 * math.pi * 110 * (i / SR)) * 0.3 + (rng.random() * 2 - 1) * 0.25) * math.exp(-3.5 * (i / SR))
        for i in range(n)
    ])
    # 8. UI click
    n = int(SR * 0.08)
    write_wav(os.path.join(OUT_ROOT, "sfx", "ui_click.wav"), [
        math.sin(2 * math.pi * 920 * (i / SR)) * 0.35 * math.exp(-35.0 * (i / SR))
        for i in range(n)
    ])
    # 9. Level up / quest complete
    s = synth_note(523.25, 0.14, "sine", 0.3) + synth_note(659.25, 0.14, "sine", 0.3) + synth_note(783.99, 0.28, "sine", 0.35)
    write_wav(os.path.join(OUT_ROOT, "sfx", "level_up.wav"), s)
    # 10. Enemy death
    n = int(SR * 0.40)
    write_wav(os.path.join(OUT_ROOT, "sfx", "enemy_death.wav"), [
        (math.sin(2 * math.pi * (240 - 180 * (i / n)) * (i / SR)) * 0.5 + (rng.random() * 2 - 1) * 0.25) * math.exp(-6.0 * (i / SR))
        for i in range(n)
    ])


def main():
    make_bgm(os.path.join(OUT_ROOT, "bgm", "bgm_menu.wav"), [220.0, 196.0, 174.61, 164.81], 92, "pad", False)
    make_bgm(os.path.join(OUT_ROOT, "bgm", "bgm_hub.wav"), [246.94, 220.0, 196.0, 220.0], 86, "sine", False)
    make_bgm(os.path.join(OUT_ROOT, "bgm", "bgm_explore.wav"), [196.0, 174.61, 164.81, 146.83], 104, "saw", True)
    make_bgm(os.path.join(OUT_ROOT, "bgm", "bgm_combat.wav"), [220.0, 246.94, 261.63, 293.66], 136, "saw", True)
    make_bgm(os.path.join(OUT_ROOT, "bgm", "bgm_boss.wav"), [146.83, 164.81, 174.61, 220.0], 150, "saw", True)
    make_sfx()
    print("Generated 5 BGM tracks and 10 SFX WAV files.")


if __name__ == "__main__":
    main()
