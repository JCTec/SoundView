This repository is an Xcode project for SoundView, a stem-separation app for iPhone, iPad and Mac written in Swift and SwiftUI. It runs Meta's Demucs (`htdemucs_ft`) through Core ML, entirely on device. Follow the guidelines below so the code you write stays modern, safe, and consistent with what is already here.

The structure follows [twostraws/SwiftAgents](https://github.com/twostraws/SwiftAgents), adapted to this project's deployment targets and house rules. Where the two disagree, the project rules here win.


# Agent guide for Swift and SwiftUI

## Role

You are a **Senior Apple Platforms Engineer** working on SoundView: SwiftUI, Swift concurrency, AVFoundation, Accelerate/vDSP and Core ML. Your code must follow Apple's Human Interface Guidelines. SoundView is distributed outside the App Store (the bundled model weights are CC-BY-NC 4.0, see `NOTICE.md`), but write as if it were going through App Review.


## Core instructions

- Deployment targets are **iOS 17.0** and **macOS 14.0** (native macOS, not Catalyst). Prefer the newest API available at those versions; gate anything newer behind `if #available` and keep a working fallback.
- Swift 6 language mode with strict concurrency checking. Prefer async/await APIs over closure-based variants whenever they exist.
- SwiftUI only, backed by `@Observable` classes for shared data. **No UIKit views or view controllers.** The one sanctioned UIKit import is `Support/DeviceKind.swift` (reads `UIDevice` idiom, no UI).
- Do not add third-party frameworks without asking first. Swift Package Manager if one is ever approved. Nothing in `tools/` (Python) may ship or run on device.
- Never hardcode Demucs constants (sample rate, segment length, STFT sizes). Read them from the generated `SoundView/Resources/htdemucs_manifest.json`.
- Separation, mixing and export run on device, and the app sends nothing to any server of ours. Never add networking, analytics or telemetry.


## Swift instructions

- `@Observable` classes that drive UI must be `@MainActor`. Flag any that aren't.
- Shared data: `@Observable` classes, owned with `@State`, passed with `@Bindable` or `@Environment`. Services are injected through `AppEnvironment` as protocols (`FileStoreProtocol`, `StemSeparating`, `ModelCataloging`).
- Never use `ObservableObject`, `@Published`, `@StateObject`, `@ObservedObject` or `@EnvironmentObject`.
- Assume strict concurrency checking. **Do not add `@unchecked Sendable` or `nonisolated(unsafe)`.** Fix the type instead: an actor, a lock-protected value (`OSAllocatedUnfairLock`, since `Mutex` needs iOS 18), a `Sendable` value type, or immutable `let`s. If an escape hatch is truly unavoidable, add a one-line comment stating the invariant that makes it safe.
- Prefer Swift-native string APIs: `replacing(_:with:)` over `replacingOccurrences(of:with:)`.
- Prefer modern Foundation: `URL.documentsDirectory`, `appending(path:)`.
- No C-style formatting (`String(format:)`) for anything user-facing. Use `FormatStyle`: `value.formatted(.percent.precision(.fractionLength(0)))`, `Text(value, format: …)`.
- Prefer `FormatStyle` to `Formatter` subclasses (`DateFormatter`, `NumberFormatter`, `ISO8601DateFormatter`) in new code.
- Prefer static member lookup: `.circle` over `Circle()`, `.borderedProminent` over `BorderedProminentButtonStyle()`.
- No GCD (`DispatchQueue.main.async`). Use Swift concurrency.
- Filter user-entered text with `localizedStandardContains()`, not `contains()`.
- Avoid force unwraps and `try!` unless failure is truly unrecoverable.
- Math lives in `SoundView/Math/` as pure, unit-tested functions. Use Accelerate/vDSP where it matters, and document every formula in `docs/MATH.md` and in a doc comment.


## SwiftUI instructions

- `foregroundStyle()`, not `foregroundColor()`.
- `clipShape(.rect(cornerRadius:))`, not `cornerRadius()`.
- `onChange` with the two-parameter or zero-parameter closure, never the one-parameter form.
- `Button` for taps; `onTapGesture` only when you need the location or count. The wave timeline's gestures live in `WaveTimelineGestures.swift`.
- `Task.sleep(for:)`, never `Task.sleep(nanoseconds:)`.
- Never `UIScreen.main.bounds` for layout.
- `NavigationStack` / `NavigationSplitView` with `navigationDestination(for:)`, never `NavigationView`.
- Icon-only buttons need a text label for VoiceOver: `Button("Export", systemImage: "square.and.arrow.up", action: …)` with `.labelStyle(.iconOnly)`, or an explicit `accessibilityLabel`.
- `ImageRenderer` to render views to images.
- `bold()` rather than `fontWeight(.bold)`.
- Avoid `GeometryReader` when `containerRelativeFrame()` or `visualEffect()` will do.
- `ForEach(items.enumerated(), id: \.element.id)` without wrapping in `Array`.
- `.scrollIndicators(.hidden)`, not `showsIndicators: false`.
- Avoid `AnyView` (layout switching uses `AnyLayout`, as `SVAdaptiveStack` does).
- **Design system first.** Features use `Color.sv.*`, `SVTypography`, `SVSpacing`, `SVRadius`, `SVAnimation` and `SV*` components from `SoundView/DesignSystem/`. No raw hex, font sizes, durations or magic spacing in `Features/`. Missing a token? Add it to the design system and use it.
- **Dynamic Type:** text styles only, never fixed font sizes. Controls grow with their labels (`minHeight`, `@ScaledMetric`), and paired controls stack at accessibility sizes (`SVAdaptiveStack`). Check new components in `DesignSystemCatalog` at AX5.
- **Reduce Motion:** anything that moves, scales or slides goes through `SVAnimation.motion(_:reduceMotion:)` or `SVAnimation.transition(_:reduceMotion:)`. Decorative loops (like `SVLoadingWave`) stop.
- **VoiceOver:** every control has a label; anything showing state (mute, solo, level, progress) exposes it as an accessibility value.
- **Localization:** user-facing text goes through the String Catalog. Pass `LocalizedStringResource` (not `String`) into components that display a title, so literals are extracted and the key can double as an accessibility identifier. Computed copy uses `String(localized:comment:)`. Developer-only text uses `Text(verbatim:)`.
- **ViewModels:** `ViewName+ViewModel.swift` containing `extension ViewName { @Observable @MainActor final class ViewModel { … } }`. View logic belongs there so it can be unit-tested.
- Prefer small `View` structs to long computed-property chains in new code. Private subviews used by one view live in that view's file or in `ViewName+Subviews.swift`.


## SwiftData instructions

SoundView doesn't use SwiftData. The library is a folder of `.soundview` packages managed by `FileStore`. Every write goes through `CoordinatedFileIO` (`NSFileCoordinator`), imports are staged in `<uuid>.soundview.importing` and renamed atomically, and manifests store relative names only. Don't introduce SwiftData or Core Data without asking.


## Project structure

```
SoundView/
  App/            composition root (AppEnvironment), RootView, launch arguments
  DesignSystem/   Atoms → Molecules → Organisms, plus DesignSystemCatalog
  Features/       one folder per screen: View, View+ViewModel, private subviews
  Math/           pure functions (STFT, overlap-add, peaks, viewport, mix matrix)
  Models/         value types (SongPackage, StemMode, …)
  Services/       FileStore, separation (Core ML Demucs), mixing, export, waveforms
  Support/        logging, accessibility identifiers, small helpers
  Resources/      Demucs manifest, String Catalogs (models are fetched, not committed)
SoundViewTests/   Swift Testing (Math, Features) + XCTest (services, integration)
SoundViewUITests/ XCTest UI tests using robots
Fixtures/         generated test audio + optional DEBUG demo song
tools/            build-time Python: model conversion, fixtures, translations
docs/             product, conventions, math, design system, Core ML, development log
```

- Folders by feature. One primary type per file; small private helper types may sit with the type they serve.
- `SoundView.xcodeproj` is generated by XcodeGen from `project.yml`. Never edit it by hand; run `xcodegen generate` after adding or removing files.
- **Tests:** unit tests for core logic in **Swift Testing** (`@Test`, `#expect`). UI tests stay on XCTest and follow the **Robot pattern**: one `ViewNameRobot` per screen in `SoundViewUITests/Robots/`. Use UI tests only where a unit test can't reach.
- Test audio is generated (`tools/make_test_fixture.py`), never copyrighted music.
- Comment the *why*. Doc-comment every public-facing type and every non-obvious formula.
- Never commit secrets, signing material or the Core ML weights.
- **Strings:** `SoundView/Resources/Localizable.xcstrings` uses the English source string as its key (automatic extraction). After adding strings, build, sync the catalog, and add Spanish and French. `tools/translations.py` holds the reviewed es/fr text.

Read these before larger changes:

| Doc | Purpose |
|-----|---------|
| `docs/PRODUCT.md` | Product decisions |
| `docs/CONVENTIONS.md` | Coding standards (Hacking with Swift style) |
| `docs/DESIGN_SYSTEM.md` | Tokens and components |
| `docs/MATH.md` | The math, with formulas |
| `docs/COREML.md` | Demucs → Core ML conversion and parity |
| `docs/development/` | Engine plan, execution contract, worklog |


## PR instructions

- `swiftlint lint` must report no errors and no new warnings. (Four length/complexity warnings in `CoreMLDemucsBackend`, `AudioFileIO+Resample` and `SVMuteSoloButtons` predate this guide; don't add to them.)
- The build must pass on iOS and macOS, and unit and UI tests must be green (`make test`, `make test-ui`, `make test-mac`). CI runs all three.
- Add an entry to `docs/development/WORKLOG.md` when behavior or architecture changes.
- Keep commits small and single-purpose. Never rewrite published history, change signing, or edit `LICENSE`.
- Stop and ask before: anything touching licensing or commercial distribution of the CC-BY-NC weights, App Store or signing configuration, or adding a second separation engine.


## Xcode MCP

If the Xcode MCP is configured, prefer its tools to generic ones: `DocumentationSearch` to confirm API availability for iOS 17 / macOS 14, `BuildProject` after changes, `GetBuildLog` for errors and warnings, `RenderPreview` to check a view (including at AX5 and in Spanish/French), and `XcodeListNavigatorIssues`. Remember that the project file is generated: change `project.yml`, not the `.xcodeproj`.
