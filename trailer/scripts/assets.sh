#!/bin/sh
# Copies the game's fonts, audio and art into public/, and renders portraits with Godot.
# Run from trailer/: GODOT=/path/to/godot sh scripts/assets.sh
# The gameplay clips come separately: sh scripts/record.sh, then node scripts/clips.mjs.
set -e
cd "$(dirname "$0")/.."
GAME=..
mkdir -p public/audio public/fonts public/art/badges public/art/wall public/art/portraits
cp "$GAME"/audio/bgm/*.wav public/audio/
for s in stamp bell correct flag record_scratch scan pop murmur paper_slide wrong click heartbeat alert; do cp "$GAME/audio/sfx/$s.wav" public/audio/; done
cp "$GAME"/fonts/Jersey20-Regular.ttf "$GAME"/fonts/JetBrainsMono.ttf public/fonts/
cp "$GAME"/art/achievements/*.svg public/art/badges/
cp "$GAME"/art/wall/sticker_*.png public/art/wall/
"${GODOT:?set GODOT to your Godot executable}" --path "$GAME" --resolution 1280x720 --script "$(pwd)/scripts/portraits.gd" -- "$(pwd)/public/art/portraits"
echo "assets: ready"
