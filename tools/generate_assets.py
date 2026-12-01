#!/usr/bin/env python3
"""
Procedural original asset generator for Runway City — From Zero to Empire.
Generates 100% original royalty-free WAV audio assets and SVG project icon.
"""
import math
import os
import struct
import wave


def write_wav(path: str, samples: list[float], sample_rate: int = 22050) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        frames = bytearray()
        for s in samples:
            clamped = max(-0.98, min(0.98, s))
            frames.extend(struct.pack("<h", int(clamped * 32767)))
        wf.writeframes(bytes(frames))


def make_tone(freq: float, dur: float, amp: float = 0.25, sr: int = 22050, fade: float = 0.03) -> list[float]:
    n = int(dur * sr)
    fade_n = max(1, int(fade * sr))
    out: list[float] = []
    for i in range(n):
        t = i / sr
        env = 1.0
        if i < fade_n:
            env = i / fade_n
        elif i > n - fade_n:
            env = (n - i) / fade_n
        val = math.sin(2.0 * math.pi * freq * t) + 0.25 * math.sin(4.0 * math.pi * freq * t)
        out.append(val * amp * env)
    return out


def generate_all() -> None:
    sr = 22050
    # 1. UI Click
    write_wav("assets/audio/ui_click.wav", make_tone(660.0, 0.06, 0.20, sr, 0.01), sr)

    # 2. Cash Register / Sale Chime (C5 -> E5 -> G5)
    sale = make_tone(523.25, 0.09, 0.22, sr, 0.01) + make_tone(659.25, 0.09, 0.22, sr, 0.01) + make_tone(783.99, 0.18, 0.24, sr, 0.02)
    write_wav("assets/audio/cash_chime.wav", sale, sr)

    # 3. Milestone / Chapter Fanfare
    fanfare = (
        make_tone(440.0, 0.12, 0.22, sr, 0.015)
        + make_tone(554.37, 0.12, 0.22, sr, 0.015)
        + make_tone(659.25, 0.14, 0.24, sr, 0.015)
        + make_tone(880.0, 0.35, 0.26, sr, 0.04)
    )
    write_wav("assets/audio/milestone_fanfare.wav", fanfare, sr)

    # 4. Warning / Alert Pop
    alert = make_tone(330.0, 0.12, 0.20, sr, 0.01) + make_tone(277.18, 0.20, 0.20, sr, 0.02)
    write_wav("assets/audio/alert_pop.wav", alert, sr)

    # 5. Gentle City Ambient Music Loop (8 seconds, warm pentatonic chord progression)
    chords = [
        (261.63, 329.63, 392.00),  # C major
        (220.00, 261.63, 329.63),  # A minor
        (174.61, 220.00, 261.63),  # F major
        (196.00, 246.94, 293.66),  # G major
    ]
    dur_total = 8.0
    n_total = int(dur_total * sr)
    music: list[float] = []
    for i in range(n_total):
        t = i / sr
        chord_idx = int(t / 2.0) % len(chords)
        local_t = t % 2.0
        env = math.sin(math.pi * (local_t / 2.0)) ** 0.5
        c = chords[chord_idx]
        pad = (
            math.sin(2.0 * math.pi * c[0] * t)
            + 0.7 * math.sin(2.0 * math.pi * c[1] * t)
            + 0.6 * math.sin(2.0 * math.pi * c[2] * t)
        ) / 3.0
        # Soft bass pulse
        bass = 0.35 * math.sin(2.0 * math.pi * (c[0] * 0.5) * t)
        music.append((pad * 0.11 + bass * 0.07) * (0.6 + 0.4 * env))
    write_wav("assets/audio/city_ambient_loop.wav", music, sr)

    # 5b. Synth Coast FM (Upbeat 8-second coastal retro-synth arpeggio for in-car radio)
    arp_notes = [261.63, 329.63, 392.00, 523.25, 392.00, 329.63, 293.66, 392.00]
    synth_fm: list[float] = []
    for i in range(n_total):
        t = i / sr
        step_idx = int(t * 4.0) % len(arp_notes)
        note_t = (t * 4.0) % 1.0
        env = max(0.0, 1.0 - note_t * 0.75)
        lead_f = arp_notes[step_idx]
        # Warm saw-ish harmonic blend
        lead = (
            math.sin(2.0 * math.pi * lead_f * t)
            + 0.45 * math.sin(4.0 * math.pi * lead_f * t)
            + 0.22 * math.sin(6.0 * math.pi * lead_f * t)
        ) / 1.67
        bass_f = 130.81 if (int(t / 2.0) % 2 == 0) else 98.00
        bass_pulse = 0.5 + 0.5 * math.sin(2.0 * math.pi * 2.0 * t)
        bass = math.sin(2.0 * math.pi * bass_f * t) * bass_pulse
        synth_fm.append(lead * 0.13 * env + bass * 0.10)
    write_wav("assets/audio/synth_coast_fm.wav", synth_fm, sr)

    # 6. Procedural Vehicle Engine Hum loop (2.0s warm low rumble)
    eng = []
    for i in range(int(sr * 2.0)):
        t = i / sr
        s = (
            0.14 * math.sin(2.0 * math.pi * 55.0 * t)
            + 0.08 * math.sin(2.0 * math.pi * 110.0 * t)
            + 0.04 * math.sin(2.0 * math.pi * 165.0 * t)
        )
        eng.append(s)
    write_wav("assets/audio/engine_hum.wav", eng, sr)

    # 7. Arcade Car Horn (0.38s dual-tone coastal coupe horn)
    horn = []
    n_horn = int(sr * 0.38)
    for i in range(n_horn):
        t = i / sr
        env = min(1.0, t / 0.02) * min(1.0, (0.38 - t) / 0.04)
        s = (0.28 * math.sin(2.0 * math.pi * 415.3 * t) + 0.22 * math.sin(2.0 * math.pi * 523.25 * t)) * env
        horn.append(s)
    write_wav("assets/audio/car_horn.wav", horn, sr)

    # 8. Original SVG icon
    svg = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0%" stop-color="#13293d"/>
      <stop offset="100%" stop-color="#1b4965"/>
    </linearGradient>
    <linearGradient id="gold" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#ffd166"/>
      <stop offset="100%" stop-color="#f4a261"/>
    </linearGradient>
  </defs>
  <rect width="128" height="128" rx="24" fill="url(#bg)"/>
  <rect x="20" y="64" width="18" height="44" rx="2" fill="#5fa8d3"/>
  <rect x="44" y="42" width="22" height="66" rx="2" fill="#62b6cb"/>
  <rect x="72" y="28" width="24" height="80" rx="2" fill="url(#gold)"/>
  <rect x="100" y="54" width="12" height="54" rx="2" fill="#bee9e8"/>
  <path d="M16 112 H112" stroke="#cae9ff" stroke-width="4" stroke-linecap="round"/>
  <path d="M24 44 L52 32 L78 16 L104 26" fill="none" stroke="#ffd166" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>
  <circle cx="104" cy="26" r="4" fill="#ffd166"/>
</svg>
"""
    with open("icon.svg", "w", encoding="utf-8") as f:
        f.write(svg)


if __name__ == "__main__":
    generate_all()
    print("Generated Runway City audio & SVG assets successfully.")
