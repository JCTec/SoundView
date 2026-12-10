# Audio fixtures (tests only)

| File | What it is | Used by |
|------|------------|---------|
| `synthetic-clip.m4a` | 10 s · stereo · 44.1 kHz · AAC. Tones plus noise, no real music. | `SoundViewTests` via `TestFixtures.clipURL` |

Regenerate it with:

```bash
python3 tools/make_test_fixture.py
```

The script uses the Python standard library to render the signal (bass tone,
stepped melody, a vibrato pad, noise bursts on the beat, a low noise floor; the
noise is seeded, so the PCM is the same every run) and macOS's `afconvert` to
encode AAC. AAC keeps the tests on a compressed decoder, the same path a real
import takes.

The separation E2E test (`SeparationE2ETests`) runs Demucs on the first 8 s of
this clip when the Core ML models are installed, and skips otherwise. Parity
against Meta's PyTorch forward is checked in Python by
`tools/convert_htdemucs.py --validate`, not here.

The DEBUG demo song is separate: see [`../DemoSong/README.md`](../DemoSong/README.md).
