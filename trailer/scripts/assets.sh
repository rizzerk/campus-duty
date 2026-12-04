#!/bin/sh
# Copies the game's fonts, audio and art into public/, and renders portraits with Godot.
# Run from trailer/: GODOT=/path/to/godot sh scripts/assets.sh
# Needs gameplay-campus-duty.mp4 in the repo root (a screen recording of a run).
set -e
cd "$(dirname "$0")/.."
GAME=..
mkdir -p public/audio public/fonts public/art/badges public/art/wall public/art/portraits
cp "$GAME"/audio/bgm/*.wav public/audio/
for s in stamp bell correct flag record_scratch scan pop murmur paper_slide wrong click; do cp "$GAME/audio/sfx/$s.wav" public/audio/; done
cp "$GAME"/fonts/Jersey20-Regular.ttf "$GAME"/fonts/JetBrainsMono.ttf public/fonts/
cp "$GAME"/art/achievements/*.svg public/art/badges/
cp "$GAME"/art/wall/sticker_*.png public/art/wall/
# The gameplay clips as JPEG frames (list in src/clips.json).
node scripts/clips.mjs "$GAME"/gameplay-campus-duty.mp4
"${GODOT:?set GODOT to your Godot executable}" --path "$GAME" --resolution 1280x720 --script "$(pwd)/scripts/portraits.gd" -- "$(pwd)/public/art/portraits"
echo "assets: ready"
