#!/usr/bin/env bash
#
# Xcode build phase: copy the optional DEBUG demo song into the app bundle.
#
# Source: Fixtures/DemoSong/ (one audio file, plus an optional stems/ folder of
# reference WAVs). Destination: <app resources>/DemoSong/. Release builds and
# an empty folder copy nothing, and the app then skips seeding.
set -euo pipefail

DEST="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/DemoSong"
rm -rf "$DEST"

if [ "${CONFIGURATION}" != "Debug" ]; then
  exit 0
fi

SRC="${SRCROOT}/Fixtures/DemoSong"
shopt -s nullglob nocaseglob
songs=("$SRC"/*.{mp3,m4a,wav,aif,aiff,caf})
if [ ${#songs[@]} -eq 0 ]; then
  echo "note: no demo song in Fixtures/DemoSong; DEBUG launch will skip seeding."
  exit 0
fi

mkdir -p "$DEST"
cp "${songs[0]}" "$DEST/"
if [ -d "$SRC/stems" ]; then
  mkdir -p "$DEST/stems"
  cp "$SRC"/stems/*.wav "$DEST/stems/" 2>/dev/null || true
fi
echo "Embedded demo song: $(basename "${songs[0]}")"
