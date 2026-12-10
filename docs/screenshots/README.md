# Screenshots

These are **review** captures, for checking UI changes. Marketing images (captioned,
every device size, Instagram, the README hero) come from a separate pipeline:
see [`docs/SCREENSHOTS.md`](../SCREENSHOTS.md).

Review captures of SoundView. 03–07 come from `ScreenshotReviewTests` running
against the preview library (`-previewLibrary`): sample packages whose stems
are synthesized tones and noise (`PreviewStemSynth`), so the waveforms are drawn
by the real decode → peak tiers → canvas pipeline.

| File | Device | Screen | Source |
|------|--------|--------|--------|
| `01-iphone-library-empty.png` | iPhone 17 | Empty library | Manual, 2026-07-10 (older build, before the About button) |
| `02-iphone-library-seeded.png` | iPhone 17 | Library with packages on disk | Manual, 2026-07-10 (older build) |
| `03-iphone-library-preview.png` | iPhone 17 | Library, preview packages | `testCaptureCompactReviewScreens` |
| `04-iphone-stem-view.png` | iPhone 17 | Stem lanes + transport | `testCaptureCompactReviewScreens` |
| `05-iphone-separation.png` | iPhone 17 | Stem-mode picker + progress | `testCaptureCompactReviewScreens` |
| `06-iphone-recorder.png` | iPhone 17 | Recorder sheet | `testCaptureCompactReviewScreens` |
| `07-ipad-desk-stems.png` | iPad Pro 13″ | Library sidebar + stem desk | `testCaptureDeskReviewScreens` |
| `08-mac-window.png` | Mac | Stem desk in a window | `testCaptureMacWindow` (see below) |

## Regenerate

Each test skips on destinations it doesn't target. PNGs land in
`/tmp/soundview-shots/`; copy the numbered ones here.

```bash
make screenshots    # iPhone: 03–06, plus the AX5 catalog pages
xcodebuild test -project SoundView.xcodeproj -scheme SoundView \
  -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5)' \
  -only-testing:SoundViewUITests/ScreenshotReviewTests/testCaptureDeskReviewScreens \
  CODE_SIGNING_ALLOWED=NO     # iPad: 07
```

### Mac window (08)

macOS UI tests need a signed test runner, so `testCaptureMacWindow` runs only
from Xcode with your team selected (scheme SoundView, destination My Mac). Or
capture by hand: run the Debug app with the launch arguments
`-previewLibrary -openSong midnight`, then press ⇧⌘4, Space, and click the
window. Save it here as `08-mac-window.png`.

## Accessibility review shots (not committed)

`testCaptureCatalogAtLargestDynamicType` opens the design-system catalog
(DEBUG `-designCatalog`) at the largest Dynamic Type size (AX5) and writes
`catalog-ax5-1…6.png` to the same folder. Look through them after any change
to a design-system component.
