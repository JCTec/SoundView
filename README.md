# SoundView

<p align="center">
  <img src="docs/assets/hero.png" alt="SoundView: every song, in stems. iPhone, iPad and Mac." width="900">
</p>

**Split any song into vocals, drums, bass and the rest, on your iPhone, iPad or Mac, with Meta's Demucs running on device through Core ML.**

[![CI](https://github.com/JCTec/SoundView/actions/workflows/ci.yml/badge.svg)](https://github.com/JCTec/SoundView/actions/workflows/ci.yml)
[![Code: MIT](https://img.shields.io/badge/code-MIT-blue.svg)](LICENSE)
[![Models: CC--BY--NC](https://img.shields.io/badge/models-CC--BY--NC%204.0-lightgrey.svg)](NOTICE.md)
![Platforms](https://img.shields.io/badge/platforms-iOS%2017%20%C2%B7%20macOS%2014-black.svg)
![Swift 6](https://img.shields.io/badge/Swift-6.0-orange.svg)

<p align="center">
  <img src="docs/screenshots/04-iphone-stem-view.png" alt="Stem lanes on iPhone" height="420">
  &nbsp;
  <img src="docs/screenshots/07-ipad-desk-stems.png" alt="The stem desk on iPad, with the library sidebar" height="420">
  <!-- Mac window goes here: docs/screenshots/08-mac-window.png (see docs/screenshots/README.md) -->
</p>

## What it does

- **Import or record.** Pick any audio file from Files, or record from the microphone.
- **Separate into four stems.** Vocals, drums, bass and other, using Meta's `htdemucs_ft`.
- **Mix.** Each stem gets a waveform lane with mute, solo and volume, on a shared,
  zoomable timeline.
- **Export.** The current mix, every stem zipped, or the stems you pick, as WAV or M4A.

Separation, mixing and export run on device, and SoundView sends nothing to any
server of ours. There is no account.

## How it works

```
Import/Record
    → StemSeparator
        → CoreMLDemucsBackend            // sole production engine
            → AudioFileIO (mp3/wav/m4a → 44.1k stereo)
            → per 7.8s chunk:
                DemucsSpec.forward (vDSP STFT → complex-as-channels)
                × 4 Core ML models (one per stem, owned-source select)
                iSTFT(spec_stem) + wave_stem                 // hybrid branches
            → StemAssembly (OverlapAddStreamer + WAVStreamWriter)
            → package stems/ + energy tags
```

`htdemucs_ft` is a bag of four fine-tuned Hybrid Transformer Demucs models, and
source *i* comes from model *i*. Core ML can't convert PyTorch's complex STFT, so
the STFT and iSTFT run in Swift with vDSP and the converted models see only real
tensors. The decomposition matches Meta's forward pass at ≥117 dB SNR, and the
fp16 stems match PyTorch's end to end at ≥25 dB SNR. Chunks are cross-faded with a Hann
overlap-add and streamed to disk, so memory stays flat on long tracks.

The full story, including the op workarounds and the parity tables, is in
**[docs/COREML.md](docs/COREML.md)**. The formulas are in
[docs/MATH.md](docs/MATH.md).

## Storage and sync

- **Packages.** Each song is a `<uuid>.soundview` folder holding the original audio,
  `manifest.json`, `mix.json` (gains, mute, solo) and `stems/`. Manifests store
  names relative to the package, so a package can move between devices intact.
- **Where the library lives.** When iCloud is on, under the app's iCloud Drive
  container (`iCloud.com.soundview.app`, `Documents/Packages`), so it is in the
  user's own iCloud Drive and syncs between their devices. iCloud sync is done by
  the system, not by SoundView. When iCloud is off or unavailable (including in the
  Simulator), the library stays local in Application Support. The library header
  says which one is in use.
- **Coordinated access.** Every read and write goes through `CoordinatedFileIO`
  (`NSFileCoordinator`), so iCloud never sees a half-written file. Imports are
  staged in `<uuid>.soundview.importing` and renamed into place atomically, so the
  library never lists a partial song.

`FileStore` is the actor that owns all of this. See `SoundView/Services/FileStore.swift`
and `SoundView/Services/Storage/`.

## Accessibility

- **VoiceOver.** The timeline is one adjustable element ("Playback position,
  1 minute, 20 seconds of 5 minutes"; swipe to move 5 s). Each lane's waveform
  reports what you hear ("Drums, muted, level 80%"). Mute, solo and volume name
  their stem ("Mute Vocals"). Separation start, completion and failure are
  announced, and Magic Tap plays or pauses from anywhere in the mixer.
- **Colour.** Nothing relies on colour alone. Mute and solo are a ring when off
  and a filled disc when on, lanes carry "Solo" / "Muted" badges, and Increase
  Contrast raises lane colours to AAA (checked by unit tests).
- **Dynamic Type.** Text styles only. Buttons grow with their labels, mute/solo
  hit targets scale with `@ScaledMetric`, and paired controls and library rows
  become a column at accessibility sizes (`SVAdaptiveStack`). The design-system
  catalog is captured at the largest size (AX5) by a UI test and reviewed by eye.
- **Reduce Motion.** Every animation and transition goes through
  `SVAnimation.motion` / `SVAnimation.transition`, and SwiftLint fails the build
  on one that doesn't. Under Reduce Motion, state flips are instant, slides become
  cross-fades, and the loading wave holds still.
- **Keyboard (Mac).** Space, ⌘← / ⌘→, ⌘E, plus ⌥1–⌥6 mute and ⌥⇧1–⌥⇧6 solo per
  lane. The timeline and volume sliders take focus and arrow keys.
- **Languages.** English, Spanish and French through a String Catalog, including
  plurals and the microphone prompt.

Behaviour, the keyboard map and the device-pass script are in
[`docs/ACCESSIBILITY.md`](docs/ACCESSIBILITY.md). The VoiceOver device pass
(import, separate, mix, export on iPhone and Mac) is written down there but
has not been run yet. Audio graphs or sonification for the waveforms aren't
covered.

## Testing

| Suite | Framework | What it covers |
|-------|-----------|----------------|
| `SoundViewTests/Math`, `Features` | Swift Testing | STFT, overlap-add, peaks, viewport, mix matrix, contrast, lane accessibility values, announcements, seeking |
| `SoundViewTests` (services) | XCTest | FileStore packages, export, waveform cache, separation end to end |
| `SoundViewUITests` | XCTest, Robot pattern | Library, stem view, mute/solo, screenshots |

- The unit-test fixture is a generated 10-second clip of tones and noise
  (`tools/make_test_fixture.py`), never real music.
- The separation end-to-end test runs only when the Core ML models are present,
  and skips otherwise.
- UI tests run against a preview library (`-previewLibrary`) with synthesized
  stems, so they exercise the real waveform pipeline without the models.
- CI ([`ci.yml`](.github/workflows/ci.yml)) runs on every push and PR: SwiftLint,
  unit tests and UI tests on an iPhone simulator, plus a native macOS build with
  the unit tests.

```bash
make test        # unit + integration, iPhone simulator
make test-ui     # Robot-pattern UI tests, iPhone simulator
make test-mac    # unit + integration on macOS
make lint
```

## Build and run

Requirements: Xcode 16 or later, [XcodeGen](https://github.com/yonaskolb/XcodeGen),
and [SwiftLint](https://github.com/realm/SwiftLint) (`brew install xcodegen swiftlint`).

```bash
git clone https://github.com/JCTec/SoundView.git
cd SoundView
make bootstrap     # fetch the Demucs models + generate the Xcode project
make open          # open in Xcode
```

`make help` lists every target. `SoundView.xcodeproj` is generated from
`project.yml`, so don't edit it by hand.

**The models (about 412 MB) aren't in git.** The weights are CC-BY-NC, so they're
published as a GitHub Release, not committed. `make models` downloads them into
`SoundView/Resources/`. You can also regenerate them from Meta's checkpoint with
`python tools/convert_htdemucs.py` (see [docs/COREML.md](docs/COREML.md)). Without
them the app still builds and runs: you can import, record, mix and export, but
separation shows as unavailable.

**Demo song (optional, DEBUG only).** Put an audio file in `Fixtures/DemoSong/`
and Debug builds seed it into an empty library. Without one, seeding is skipped.
See [Fixtures/DemoSong/README.md](Fixtures/DemoSong/README.md).

## License and credits

- **Code:** MIT, see [LICENSE](LICENSE).
- **Demucs:** source MIT © Meta Platforms. The `htdemucs_ft` weights are
  **CC-BY-NC 4.0** (research and personal use). SoundView is a free, open-source,
  non-commercial project and bundles them on that basis. It is not distributed
  commercially or on the App Store.
- **Paper:** Alexandre Défossez, *Hybrid Transformers for Music Source Separation*,
  ISMIR 2023 ([arXiv:2211.08553](https://arxiv.org/abs/2211.08553)). Please cite it
  if you build on this work.

Full attribution is in [NOTICE.md](NOTICE.md) and on the app's About screen.

## Status

| Ready | Notes |
|-------|-------|
| Separation engine | Meta Demucs `htdemucs_ft`, four models → Core ML, on device |
| Conversion parity | STFT boundary ≥117 dB vs Meta's forward; stems ≥25 dB at fp16 |
| Library | `.soundview` packages, iCloud Drive with local fallback |
| Stem mixer | Multi-lane play, mute, solo, volume |
| Export | Mix, all stems (zip) or picked stems, WAV or M4A |
| Platforms | iPhone, iPad desk layout, native Mac |
| Accessibility, localization | VoiceOver timeline and announcements, Increase Contrast, Reduce Motion, Mac keyboard, Dynamic Type to AX5, en/es/fr |

| Not ready yet |
|---------------|
| App icon artwork (a generated placeholder ships for now: `make app-icon`) |
| Runtime and peak memory measured on a real iPhone |
| Models release asset (`models-v1`) published |

## Marketing assets

Captioned screenshots for every device size, Instagram posts and the hero above
are generated from the real app: fastlane `snapshot` captures them on three
simulators, and an AppKit script adds the captions from `Marketing/copy.json`.
Run `make marketing-screens` to capture and render, or `make marketing` to
re-render only. See [docs/SCREENSHOTS.md](docs/SCREENSHOTS.md). The images use
App Store sizes, but SoundView isn't distributed there.

## Repository layout

```
SoundView/                 app sources (SwiftUI only)
  App/                     composition root, RootView, launch arguments
  DesignSystem/            tokens and SV* components, plus the catalog
  Features/                one folder per screen (View, View+ViewModel)
  Math/                    pure, unit-tested DSP functions
  Services/                FileStore, separation, mixing, export, waveforms
SoundViewTests/            Swift Testing + XCTest
SoundViewUITests/          Robot-pattern UI tests
Fixtures/                  generated test audio, optional demo song
tools/                     build-time Python (model conversion, fixtures, translations)
docs/                      product, conventions, math, design system, Core ML
docs/development/          engine plan, mission, worklog
project.yml                XcodeGen spec
```

| Document | Contents |
|----------|----------|
| [docs/PRODUCT.md](docs/PRODUCT.md) | Product decisions |
| [docs/CONVENTIONS.md](docs/CONVENTIONS.md) | Coding standards |
| [docs/MATH.md](docs/MATH.md) | The math, with formulas |
| [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) | Tokens and components |
| [docs/COREML.md](docs/COREML.md) | Demucs → Core ML conversion and parity |
| [docs/screenshots/](docs/screenshots/) | Review captures and how to regenerate them |
| [docs/development/](docs/development/) | Engine plan, mission, worklog |
| [AGENTS.md](AGENTS.md) | Rules for coding agents (and humans) |

## Principles

- **Design system first.** Screens use `Color.sv.*`, `SV*` components and tokens only.
- **SwiftUI only.** No UIKit views.
- **ViewModels** live in `ViewName+ViewModel.swift` as `extension ViewName { @Observable final class ViewModel }`.
- **Robot pattern.** One `ViewNameRobot` per screen for UI tests.
- **Strict concurrency.** Swift 6 mode, no `@unchecked Sendable` or `nonisolated(unsafe)`.
- **Pure math.** `Math/` holds pure, unit-tested functions, using Accelerate/vDSP where it matters.
- **XcodeGen** for the project, **SwiftLint** clean.

## How this was built

I build SoundView with AI coding agents, with a human in the loop: I set the
direction and make the product, licensing and architecture calls, agents write
much of the code and docs, and I review, test and decide what lands. The plan,
the execution contract the agents work to, and a running worklog are in
[docs/development/](docs/development/), and the rules agents follow are in
[AGENTS.md](AGENTS.md).

## Contributing and security

See [CONTRIBUTING.md](CONTRIBUTING.md) and [SECURITY.md](SECURITY.md).
