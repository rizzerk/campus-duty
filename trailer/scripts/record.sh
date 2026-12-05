#!/bin/sh
# Records the trailer's gameplay: each line of scripts/takes.txt is one run of the game played by
# scripts/record.gd, saved as footage/<name>.mp4 (2880x1620, sound effects only) with
# footage/<name>.json, the log of what happened when. 1.5 times 1080p, so the trailer's camera can
# zoom in without blurring. A take records at 60 fps unless its line says --fps=30 (fine for
# clips only shown small, and for still screens).
#   GODOT=/path/to/godot sh scripts/record.sh            every take
#   GODOT=/path/to/godot sh scripts/record.sh market     only the takes named
#   JOBS=2 sh scripts/record.sh                          takes recorded at once (default 3)
# Run from trailer/. A temporary override.cfg in the game folder renders the 1280x720 game at
# 2880x1620 (same layout, scaled 2.25x) and points user:// at a folder of its own, so a take never
# touches the player's saves, settings, achievements or playtest log. It is removed when the script
# ends, even on failure.
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
GAME="$(cd .. && pwd)"

# One take, run by the xargs below: record, then keep an H.264 copy (MJPEG is ~30 MB a second).
if [ "$1" = "--one" ]; then
	name=$(printf '%s' "$2" | cut -d'|' -f1 | tr -d ' ')
	args=$(printf '%s' "$2" | cut -d'|' -f2-)
	fps=$(printf '%s' "$args" | sed -n 's/.*--fps=\([0-9][0-9]*\).*/\1/p')
	if [ -z "$fps" ]; then
		fps=60
		args="$args --fps=60"
	fi
	echo "take $name: $args"
	rm -f "footage/$name.mp4"
	# shellcheck disable=SC2086
	"$GODOT" --path "$GAME" --write-movie "$(pwd)/footage/$name.avi" --fixed-fps "$fps" \
		--script "$(pwd)/scripts/record.gd" -- $args --log="$(pwd)/footage/$name.json" </dev/null 2>&1 \
		| grep -E 'SCRIPT ERROR|^ERROR|movie length' | sed "s/^/  $name: /" || true
	if [ ! -s "footage/$name.avi" ]; then
		echo "  $name: FAILED, no movie written"
		exit 1
	fi
	# Godot's AVI can't index past 2 GB: frames after that come out scrambled.
	if [ "$(wc -c < "footage/$name.avi")" -gt 2000000000 ]; then
		echo "  $name: WARNING: over 2 GB, the end of this take is scrambled. Shorten it (--seconds, --students)."
	fi
	npx remotion ffmpeg -v error -y -i "footage/$name.avi" -c:v libx264 -preset fast -crf 16 -pix_fmt yuv420p \
		-c:a aac -b:a 192k "footage/$name.mp4" </dev/null && rm -f "footage/$name.avi"
	exit 0
fi

OVERRIDE="$GAME/override.cfg"
if [ -e "$OVERRIDE" ]; then
	echo "record: $OVERRIDE already exists; move it away first"
	exit 1
fi
trap 'rm -f "$OVERRIDE"' EXIT
trap 'exit 130' INT TERM
printf '[application]\n\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="Campus Duty trailer takes"\n\n[display]\n\nwindow/size/viewport_width=2880\nwindow/size/viewport_height=1620\nwindow/stretch/scale=2.25\n\n[editor]\n\nmovie_writer/mjpeg_quality=0.6\n' > "$OVERRIDE"
mkdir -p footage
grep -v '^#' scripts/takes.txt | grep -v '^[[:space:]]*$' \
	| awk -F'|' -v want=" $* " '{ n = $1; gsub(/ /, "", n); if (want == "  " || index(want, " " n " ")) print }' \
	| tr '\n' '\0' | xargs -0 -P "${JOBS:-3}" -I{} sh "$(pwd)/scripts/record.sh" --one {} \
	|| { echo "record: some takes failed (see above)"; exit 1; }
