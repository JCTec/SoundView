# Demo song (DEBUG only, optional)

Drop **one** audio file here (`.mp3`, `.m4a`, `.wav`, `.aif`, `.aiff` or `.caf`).
On Debug builds, `scripts/embed-demo-song.sh` copies it into the app, and the
first launch imports it into the library so there is a real track to work with.
The library title is the file name without its extension.

With no file here, the app skips seeding and the library starts empty. Release
builds never include this folder.

Only add audio you have the right to redistribute if you commit it.

## Optional: reference stems

To demo **Separate** on a Debug build that doesn't have the Core ML models
installed, add `stems/` next to the song, holding Demucs `htdemucs_6s` output
for it: `vocals.wav`, `drums.wav`, `bass.wav`, `guitar.wav`, `piano.wav`,
`other.wav`. You can produce them with the Demucs CLI:

```bash
python3 -m demucs -n htdemucs_6s "Fixtures/DemoSong/<song>.mp3" -o /tmp/demucs
cp /tmp/demucs/htdemucs_6s/<song>/*.wav Fixtures/DemoSong/stems/
```

`stems/` is git-ignored (about 300 MB for a five-minute song). With the models
installed, the app ignores these and runs Demucs on device.
