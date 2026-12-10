#!/usr/bin/env python3
"""Generate the synthetic audio fixture used by the unit tests.

Writes Fixtures/Audio/synthetic-clip.m4a: 10 s, stereo, 44.1 kHz, AAC.
Standard library only, plus macOS's built-in `afconvert` for the AAC encode,
so the tests still go through a compressed decoder like a real import does.

The signal is built to look like music to the code under test without being
anyone's music:

- a bass tone (55 Hz with a second harmonic), centred
- a stepped melody (A minor pentatonic), panned left
- a sustained high tone with vibrato, panned right
- decaying noise bursts on every beat (a drum stand-in)
- a low noise floor, so no second of it is digital silence

The noise uses a fixed seed, so the WAV is identical on every run.

    python3 tools/make_test_fixture.py            # writes the fixture
    python3 tools/make_test_fixture.py --wav out.wav   # also keep the PCM WAV
"""

from __future__ import annotations

import argparse
import math
import random
import shutil
import struct
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

SAMPLE_RATE = 44_100
DURATION_S = 10.0
BPM = 120
SEED = 20_260_721
ROOT = Path(__file__).resolve().parent.parent
DEFAULT_OUT = ROOT / "Fixtures" / "Audio" / "synthetic-clip.m4a"

# A minor pentatonic, one note per beat.
MELODY_HZ = [220.0, 261.63, 293.66, 329.63, 392.0, 329.63, 293.66, 261.63]


def render() -> list[tuple[float, float]]:
    """Return the clip as (left, right) float samples in [-1, 1]."""
    rng = random.Random(SEED)
    beat = 60.0 / BPM
    frames = int(SAMPLE_RATE * DURATION_S)
    out: list[tuple[float, float]] = []
    burst_env = 0.0
    for n in range(frames):
        t = n / SAMPLE_RATE
        beat_index = int(t / beat)
        beat_phase = t - beat_index * beat

        bass = 0.22 * math.sin(2 * math.pi * 55 * t) + 0.08 * math.sin(2 * math.pi * 110 * t)

        note = MELODY_HZ[beat_index % len(MELODY_HZ)]
        note_env = math.exp(-3.0 * beat_phase)
        melody = 0.18 * note_env * math.sin(2 * math.pi * note * t)

        vibrato = 4.0 * math.sin(2 * math.pi * 5 * t)
        pad = 0.06 * math.sin(2 * math.pi * (880 + vibrato) * t)

        if n % int(beat * SAMPLE_RATE) == 0:
            burst_env = 1.0
        burst_env *= 0.9992
        drums = 0.25 * burst_env * (rng.random() * 2 - 1)

        floor = 0.003 * (rng.random() * 2 - 1)

        left = bass + melody * 0.9 + pad * 0.3 + drums + floor
        right = bass + melody * 0.3 + pad * 0.9 + drums + floor
        out.append((left, right))
    return out


def write_wav(samples: list[tuple[float, float]], path: Path) -> None:
    peak = max(max(abs(l), abs(r)) for l, r in samples)
    gain = 0.9 / peak if peak > 0 else 1.0
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(2)
        wav.setsampwidth(2)
        wav.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for left, right in samples:
            frames += struct.pack("<hh", int(left * gain * 32767), int(right * gain * 32767))
        wav.writeframes(bytes(frames))


def encode_aac(wav_path: Path, out_path: Path) -> None:
    if shutil.which("afconvert") is None:
        sys.exit("afconvert not found: run this on macOS, or pass --wav to keep only the WAV.")
    subprocess.run(
        ["afconvert", "-f", "m4af", "-d", "aac", "-b", "128000", str(wav_path), str(out_path)],
        check=True,
    )


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT, help="M4A output path")
    parser.add_argument("--wav", type=Path, help="also write the PCM WAV here")
    args = parser.parse_args()

    samples = render()
    with tempfile.TemporaryDirectory() as tmp:
        wav_path = args.wav or Path(tmp) / "clip.wav"
        write_wav(samples, wav_path)
        args.out.parent.mkdir(parents=True, exist_ok=True)
        encode_aac(wav_path, args.out)
    print(f"wrote {args.out} ({DURATION_S:.0f} s, stereo, {SAMPLE_RATE} Hz)")


if __name__ == "__main__":
    main()
