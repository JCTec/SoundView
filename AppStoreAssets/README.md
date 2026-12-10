# SoundView Marketing Assets

Generated from fastlane snapshot captures in `fastlane/screenshots/en-US` on 2026-12-10.

These are marketing images at App Store image sizes. SoundView is **not**
distributed on the App Store: the bundled Demucs weights are CC-BY-NC 4.0
(see `NOTICE.md`). Use them for the README, releases and social posts.

**This directory is generated — do not edit it by hand.** Every run replaces
its entire contents. Captions and palettes live in `Marketing/copy.json`.

## Contents

- `AppIcon-1024.png`: the placeholder app icon (`scripts/generate_app_icon.swift`).
- `iPhone-6.9-plain/`: exact-size, upload-ready screenshots at `1320x2868`.
- `iPhone-6.9-showcase/`: captioned screenshots at `1320x2868`.
- `iPhone-6.5-plain/`: exact-size, upload-ready screenshots at `1242x2688`.
- `iPhone-6.5-showcase/`: captioned screenshots at `1242x2688`.
- `iPad-13-previews/`: captioned screenshots at `2064x2752` (3 images).
- `macOS-plain/`: exact-size, upload-ready screenshots at `2880x1800` (3 images).
- `macOS-showcase/`: captioned screenshots at `2880x1800` (3 images).

## Refreshing

```sh
bundle exec fastlane screenshots   # capture on every device, then render
bundle exec fastlane marketing     # re-render from existing captures
```

Sizes match the App Store's accepted dimensions: `1320x2868` for iPhone 6.9-inch displays, `1242x2688` for iPhone 6.5-inch displays, `2064x2752` for iPad 13-inch displays, `2880x1800` for Mac displays.
