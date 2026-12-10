# Screenshots and marketing assets

Every marketing screenshot and every generated image in the README comes from
this pipeline, ported from Dyslexify. Nothing is cropped by hand. Don't edit
anything in `AppStoreAssets/`, `InstagramAssets/` or `docs/assets/`: each run
replaces those directories entirely.

> **SoundView is not on the App Store.** The bundled Demucs weights are
> CC-BY-NC 4.0 (see [`NOTICE.md`](../NOTICE.md) and [`RELEASE.md`](RELEASE.md)).
> The images use the App Store's accepted sizes because those are a convenient,
> complete set of device frames. Nothing here talks to App Store Connect: there
> is no `deliver`, no metadata and no credentials. Use the images for the
> README, GitHub releases, the DMG page and social posts.

The quick review captures (`make screenshots` → `/tmp/soundview-shots`,
`docs/screenshots/`) are a separate thing. They show raw screens, the AX5
catalog and the Mac window, for reviewing UI changes.

## The pipeline

```
AppStoreScreenshotUITests            fastlane snapshot drives the app on
  -previewLibrary                    3 simulators, status bar pinned to 9:41
  (-showcaseSeparation)
        │
        ▼
fastlane/screenshots/en-US/          12 raw PNGs, already at image sizes
  iPhone 17 Pro Max-01-library.png
        │
        ▼
Marketing/copy.json  ──────────►  scripts/generate_marketing_assets.swift
  captions, palettes, targets         AppKit renderer
        │
        ├──► AppStoreAssets/         plain + captioned, per device size
        ├──► InstagramAssets/        3 feed posts, 1080 x 1350
        ├──► docs/assets/            README hero, feature strip, icon
        └──► AppStoreSimulatorCaptures/   committed copies of the 6.9" and
                                          iPad sources
```

| Stage | File | Property |
| --- | --- | --- |
| Capture | `SoundViewUITests/AppStoreScreenshotUITests.swift` | Frames come from the real app, so they can't drift from the UI |
| Drive | `fastlane/Snapfile`, `fastlane/Fastfile` | Same output on every run and every machine |
| Render | `scripts/generate_marketing_assets.swift` + `Marketing/copy.json` | Copy and palette changes need no Xcode, simulator or image editor |

The placeholder app icon has its own script,
`scripts/generate_app_icon.swift` (`make app-icon`). It writes the asset catalog
and `Marketing/AppIcon-1024.png`, which the renderer puts in the hero.

## Setup

fastlane needs a modern Ruby. The macOS system Ruby (2.6) is too old.

```sh
brew install ruby                                   # once
export PATH="/opt/homebrew/opt/ruby/bin:$PATH"      # or add to your shell profile
bundle install                                      # fastlane into vendor/bundle
```

fastlane is development tooling only. It never ships and the app has no
dependency on it.

## Commands

```sh
make marketing-screens             # = bundle exec fastlane screenshots: capture, then render
make marketing                     # = bundle exec fastlane marketing: re-render, no simulator
make app-icon                      # regenerate the placeholder icon
swift scripts/generate_marketing_assets.swift   # what `marketing` runs
```

`marketing` is the fast path. The 6.9-inch and iPad captures are mirrored into
`AppStoreSimulatorCaptures/` and committed, so after a copy change you can
re-render without booting a simulator.

With `fastlane/screenshots/` absent, the 6.5-inch target falls back to the
6.9-inch source and is aspect-filled, so it's *cropped*, not native. That's
fine while iterating on captions. Re-run `make marketing-screens` before
publishing.

`make test-ui` and CI skip the screenshot class. It's slow, it boots devices no
test needs, and a failure there is a marketing problem, not a broken build.

## The four screens

| `id` | Screen | Launch | Driven by |
| --- | --- | --- | --- |
| `01-library` | The library (iPhone only; see below) | `-previewLibrary` | `LibraryViewRobot` |
| `02-mixer` | Midnight Drive, Vocals soloed, playhead at 1:15 | `-previewLibrary` | `StemViewRobot.tapSolo`, `tapSkipForward`, waiting on the timeline value |
| `03-separating` | "Rehearsal" separating, 62%, Vocals and Drums found | `-previewLibrary -showcaseSeparation` | `ShowcaseSeparator` |
| `04-export` | The export sheet over the mixer | `-previewLibrary` | `StemViewRobot.tapExport` |

- **Content.** The audio is `PreviewFileStore` with `PreviewStemSynth` stems:
  synthesized tones and noise, no music, no iCloud, no models. The test waits
  until the first and last lanes report a level instead of "waveform loading",
  then captures.
- **`-showcaseSeparation`.** This swaps in `ShowcaseSeparator`, which holds the
  run at 62% until the screen goes away. Real separation would finish at a
  different moment on every machine.

## Devices

| Simulator | Native pixels | Size |
| --- | --- | --- |
| iPhone 17 Pro Max | 1320 × 2868 | 6.9-inch |
| iPhone 11 Pro Max | 1242 × 2688 | 6.5-inch |
| iPad Pro 13-inch (M5) | 2064 × 2752 | 13-inch |

These names are declared in three places that must agree:

- `fastlane/Snapfile` (`devices`)
- `fastlane/Fastfile` (`MARKETING_DEVICES`)
- `Marketing/copy.json` (`targets[].sourceDevice`)

`prepare_simulators` creates any that are missing. It uses the newest installed
iOS runtime **that supports each device type**. This differs from Dyslexify,
because newer runtimes drop old devices: iOS 27.1 no longer lists the iPhone 11
Pro Max, so it's created on 27.0.

`override_status_bar(true)` pins 9:41, full battery and full signal. There is
no `dark_mode` setting because SoundView always draws dark.

## macOS

`snapshot` has no macOS capture, so the `mac` render style composites the iPad
capture into a drawn macOS window. The iPad desk is the same layout the Mac
build shows:

1. Take `sourceStatusBarInset` (56 px) off the top.
2. Keep a top-anchored slice at a window's proportions.
3. Draw the title bar (traffic lights, app name, hairline). Its colour is
   sampled from the capture.
4. Output at 2880 × 1800.

Limits:

- **Upscaling.** The frame is upscaled about 1.4×. Use `1440x900` in
  `copy.json` for a clean downscale; it's also 16:10.
- **No library frame on the Mac.** The crop is top-anchored, and with no song
  open the iPad desk shows its empty state. The iPad and Mac targets therefore
  render `02`–`04` only.
- **Inset depends on the device.** `sourceStatusBarInset` is in source pixels
  for `sourceDevice`; change the two together.

Real Mac captures need a signed UI-test runner
(`ScreenshotReviewTests.testCaptureMacWindow`, see `docs/screenshots/README.md`).
Moving to them means pointing the Mac target at those captures with a style
that doesn't draw chrome.

## Editing the copy

Captions, subtitles, gradients and text colours live in
[`Marketing/copy.json`](../Marketing/copy.json). Edit it, run `make marketing`,
and the renders update.

- **Colours** are `[red, green, blue]` (0–255), with an optional fourth alpha
  component. The palettes are taken from the app: Pine, Fern, Amber and the
  lane colours.
- **`id` links the copy to the UI test:** `snapshot("02-mixer")` must match an
  `id`. Adding a screen means adding a `snapshot(...)` call *and* an entry in
  the JSON. If you add only one, the run fails.

## Output

`AppStoreAssets/`:

| Directory | Contents |
| --- | --- |
| `iPhone-6.9-plain/`, `iPhone-6.9-showcase/` | 4 bare / 4 captioned, 1320 × 2868 |
| `iPhone-6.5-plain/`, `iPhone-6.5-showcase/` | 4 bare / 4 captioned, 1242 × 2688 |
| `iPad-13-previews/` | 3 captioned, 2064 × 2752 |
| `macOS-plain/`, `macOS-showcase/` | 3 bare / 3 captioned Mac windows, 2880 × 1800 |
| `AppIcon-1024.png` | The placeholder icon |

`docs/assets/`:

| File | Purpose |
| --- | --- |
| `hero.png` | 2400 × 1000 banner: icon, wordmark, tagline, screens |
| `feature-01..04.png` | Captioned frames at 620 px wide |
| `app-icon.png` | 256 px icon |

`InstagramAssets/` holds three 1080 × 1350 posts (`01`, `02`, `03`). Each reuses
that screenshot's title and palette. After a UI change, look at each post's
bottom edge, where the screen is cropped.

## Environment overrides

| Variable | Default |
| --- | --- |
| `SOUNDVIEW_PROJECT_ROOT` | current directory |
| `SCREENSHOT_INPUT_DIR` | `fastlane/screenshots/en-US`, then `AppStoreSimulatorCaptures` |
| `APPSTORE_OUTPUT_DIR` | `AppStoreAssets` |
| `DOCS_ASSET_DIR` | `docs/assets` |
| `INSTAGRAM_OUTPUT_DIR` | `instagram.directory` in `copy.json` |

## CI

`.github/workflows/screenshots.yml` runs on `workflow_dispatch` and on `v*`
tags. It never runs on pull requests, because capture takes far longer than the
tests. Outputs are uploaded as artifacts. Raw captures are uploaded even when
the run fails.

## Troubleshooting

| Symptom | Cause / fix |
| --- | --- |
| `No capture found for …` | Run `make marketing-screens`. The error lists every path tried. |
| No screenshots exported | `launchArguments` was set *after* `setupSnapshot`. Use `launch(_:)` in the test. |
| A lane shows the loading wave | The capture happened before peak tiers loaded. The test waits on lanes `v` and `k`; extend that if lanes change. |
| `bundle: command not found` or a Ruby version error | Put Homebrew Ruby first on `PATH` (see Setup). |
| A device is missing | `prepare_simulators` creates it. If no runtime supports the type, install one (Xcode ▸ Settings ▸ Components) or update the three declaration sites. |
| Mac frame cut mid-toolbar | `sourceStatusBarInset` doesn't match `sourceDevice`. It's in pixels. |
