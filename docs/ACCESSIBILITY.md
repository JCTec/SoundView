# Accessibility

What SoundView supports, how it behaves where there was a choice to make, and
the device pass that backs the README's claim. A claim in the README is only as
good as the last dated pass recorded here.

## Support

| Setting | iPhone / iPad | Mac | Where it lives |
|---------|---------------|-----|----------------|
| VoiceOver | ✓ | ✓ | Labels on every control; state as values (below) |
| Voice Control | ✓ | ✓ | Mute/solo answer to "Mute Vocals" and plain "Mute" (`accessibilityInputLabels`) |
| Dynamic Type | ✓ to AX5 | n/a | Text styles, `@ScaledMetric`, `SVAdaptiveStack` |
| Reduce Motion | ✓ | ✓ | Every animation through `SVAnimation.motion` / `.transition` (SwiftLint enforces it) |
| Increase Contrast | ✓ | ✓ | Lane colours to AAA, thicker mute/solo rings, brighter unplayed wave, lane card edges |
| Differentiate Without Colour | ✓ (always on) | ✓ (always on) | Mute/solo: ring vs. filled disc; "Solo" / "Muted" badges; stem names beside every lane colour |
| Full Keyboard Access / Tab focus | ✓ | ✓ | Timeline and volume sliders take focus and arrow keys; menu shortcuts on the Mac |

### What VoiceOver hears

- **Timeline.** One element above the lanes. It reads "Playback position, 1 minute,
  20 seconds of 5 minutes". Swipe up or down to move 5 seconds. With a keyboard,
  focus it and use ← / →.
- **Lanes.** Each waveform reads its state, for example "Drums, muted, level 80%"
  or "Bass, silent while another stem is soloed".
- **Mute and solo.** "Mute Vocals" or "Solo Vocals", plus "selected" when on.
- **Volume.** "Vocals volume, 80%". It is adjustable by swiping.
- **Separation.** You hear "Separating into 4 stems." when it starts and
  "Separation finished. 4 stems ready." when it's done. A failure reads
  "Separation failed." followed by the reason. Completion and failure are
  high-priority announcements, so they aren't lost when the screen changes to
  the mixer. Cancelling makes no announcement. The progress bar reads its
  percentage.

## Speech over playback

VoiceOver speaking over a playing mix is the usual problem in audio apps.
SoundView handles it this way:

- **iPhone and iPad.** A two-finger double-tap (Magic Tap) plays or pauses from
  anywhere in the mixer. VoiceOver's own **Audio Ducking** (VoiceOver rotor ▸
  Audio Ducking) lowers SoundView's mix while VoiceOver speaks. SoundView never
  changes the mix level itself, because the level you hear is what you export.
- **Mac.** Press Space to pause before you read with VoiceOver.

## Keyboard (Mac)

| Keys | Action |
|------|--------|
| Space | Play / pause |
| ⌘← / ⌘→ | Back / forward 15 seconds |
| ⌘E | Export… |
| ⌥1 … ⌥6 | Mute lane 1…6 (in on-screen order) |
| ⌥⇧1 … ⌥⇧6 | Solo lane 1…6 |
| ← / → on the timeline | Move 5 seconds |
| ← / → (or ↑ / ↓) on a volume slider | ±5 % |
| Delete in the library sidebar | Delete the selected song (asks first) |
| ⌘N | New window (system) |

The Playback and Stems menus list every shortcut, including mute and solo for
each stem by name. They are disabled when no song is open.

## Device pass

Run this before changing any accessibility claim in the README, and record the
result below.

**Setup.** Use a real iPhone and a real Mac. Don't use the Simulator for
VoiceOver. Use a song of at least 2 minutes. Turn VoiceOver on. On the Mac, turn
on Full Keyboard Access as well (System Settings ▸ Accessibility ▸ Keyboard).

1. **Import.**
   - From the library, find and activate Import.
   - Pick the song.
   - The song row is announced, and it can be opened.
2. **Separate.**
   - Leave the default 4 stems and let separation run.
   - "Separating into 4 stems." is spoken at the start.
   - The progress bar reports a percentage when focused.
   - "Separation finished. 4 stems ready." is spoken at the end, without
     touching the screen.
   - Separate a second song. With flight mode on (or with the models removed),
     the failure announcement is spoken.
3. **Mix.**
   - Find "Playback position". Swipe up three times and check that the value
     reads 15 seconds.
   - On iPhone, Magic Tap plays and pauses. On the Mac, Space does.
   - Mute Vocals and solo Drums. Each button reads its stem and "selected".
   - Each waveform value says what you hear.
   - Each volume slider reads its stem and adjusts.
   - Mac only:
     - ⌥1 mutes the first lane and ⌥⇧2 solos the second. The Stems menu shows
       the checkmarks.
     - Using Tab alone, reach every control on the stem desk: transport, every
       mute, solo and volume control, the timeline, and Export.
     - Space activates a focused button. Note it below if Space plays instead.
4. **Export.**
   - Activate Export (⌘E on the Mac).
   - Choose an option and run it.
   - The share affordance is reachable and labelled.

Also check:

- **Increase Contrast.** Lane names, M/S rings and the wave are still legible.
- **Reduce Motion.** Mute and solo flip instantly, and nothing slides.

### Results

| Date | Device · OS | Import | Separate | Mix | Export | Notes |
|------|-------------|--------|----------|-----|--------|-------|
| _not yet run_ | | | | | | |

Not covered yet: audio graphs or sonification for the waveforms, and keyboard
zoom and pan on the wave.
