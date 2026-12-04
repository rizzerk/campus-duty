#!/bin/sh
# Boots each day's shift scene headless for a few hundred frames and fails on any script or
# engine error. Catches scene bugs the unit tests can't see (missing nodes, bad connections).
#   sh tests/smoke.sh          every day from first_day to last_day, a touch-screen shift, the evaluation per ending,
#                              then every Quick Season day and its evaluation
#   sh tests/smoke.sh 6 7      only these days
# Set GODOT if Godot isn't at the default macOS path. FRAMES sets how long each day runs.
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
FRAMES="${FRAMES:-600}"
ERRORS='SCRIPT ERROR|^ERROR:|Parse Error|Invalid call|Invalid access|Nonexistent function'
cd "$(dirname "$0")/.." || exit 1

if [ ! -x "$GODOT" ]; then
	echo "smoke: Godot not found at $GODOT (set GODOT)"
	exit 1
fi

if [ "$#" -gt 0 ]; then
	days="$*"
else
	days=$(python3 -I -c "import json; d = json.load(open('data/days.json')); print(' '.join(str(n) for n in range(d['first_day'], d['last_day'] + 1)))") || {
		echo "smoke: could not read the day range from data/days.json"
		exit 1
	}
fi
if [ -z "$days" ]; then
	echo "smoke: no days to run"
	exit 1
fi

status=0
for day in $days; do
	case "$day" in
		'' | *[!0-9]*)
			echo "smoke day $day: FAIL (not a day number)"
			status=1
			continue
			;;
	esac
	output=$("$GODOT" --headless --path . --quit-after "$FRAMES" -- --day="$day" --seed=42 2>&1)
	code=$?
	reason=""
	if [ "$code" -ne 0 ]; then
		reason="Godot exited with $code"
	elif echo "$output" | grep -Eq "$ERRORS"; then
		reason="errors in the output"
	elif ! echo "$output" | grep -q "debug_jump: day $day seed 42 -> window"; then
		reason="never reached the day $day shift (debug_jump didn't run)"
	fi
	if [ -n "$reason" ]; then
		echo "smoke day $day: FAIL ($reason)"
		echo "$output" | grep -E -A3 "$ERRORS" | head -40
		status=1
	else
		echo "smoke day $day: PASS"
	fi
done

# The end-of-season evaluation, once per ending, and the Freedom Wall, from a made-up season
# (DebugSeason), and the title with its save slots. Skipped when only some days were asked for.
if [ "$#" -eq 0 ]; then
	# The title reads the save slots to label Continue (it never writes them), and compiles the
	# save slots screen with it.
	output=$("$GODOT" --headless --path . --quit-after 120 res://scenes/main/title.tscn 2>&1)
	if [ $? -ne 0 ] || echo "$output" | grep -Eq "$ERRORS"; then
		echo "smoke title: FAIL"
		echo "$output" | grep -E -A3 "$ERRORS" | head -40
		status=1
	else
		echo "smoke title: PASS"
	fi
	output=$("$GODOT" --headless --path . --quit-after 120 -- --day=6 --seed=42 --scene=freedom_wall 2>&1)
	# The wall says how many of its notes landed inside the board; all of them must have.
	if [ $? -ne 0 ] || echo "$output" | grep -Eq "$ERRORS" || ! echo "$output" | grep -q -- "-> freedom_wall" \
		|| ! echo "$output" | grep -Eq "freedom_wall: ([1-9][0-9]*)/\1 notes on the board"; then
		echo "smoke freedom wall: FAIL"
		echo "$output" | grep -E -A3 "$ERRORS" | head -40
		status=1
	else
		echo "smoke freedom wall: PASS"
	fi
	# The Rewards pop-up (desk upgrades) open over the memo, with one already on the desk.
	output=$("$GODOT" --headless --path . --quit-after 120 -- --day=4 --seed=42 --scene=memo --rewards --upgrades=barcode_scanner 2>&1)
	if [ $? -ne 0 ] || echo "$output" | grep -Eq "$ERRORS" || ! echo "$output" | grep -q -- "-> memo"; then
		echo "smoke rewards: FAIL"
		echo "$output" | grep -E -A3 "$ERRORS" | head -40
		status=1
	else
		echo "smoke rewards: PASS"
	fi
	# A shift as a phone shows it (--touch forces the touch controls in a debug build): Pause and
	# Rulebook buttons in the top bar, no key names or key hints.
	output=$("$GODOT" --headless --path . --quit-after "$FRAMES" -- --day=6 --seed=42 --touch 2>&1)
	if [ $? -ne 0 ] || echo "$output" | grep -Eq "$ERRORS" || ! echo "$output" | grep -q "debug_jump: day 6 seed 42 -> window" \
		|| ! echo "$output" | grep -q "touch_mode: forced on by --touch"; then
		echo "smoke touch: FAIL"
		echo "$output" | grep -E -A3 "$ERRORS" | head -40
		status=1
	else
		echo "smoke touch: PASS"
	fi
	for ending in "kept:--accuracy=0.95 --integrity=99" \
		"probation:--accuracy=0.8 --integrity=70 --failed=2 --regulars=mixed" \
		"not_renewed:--accuracy=0.5 --integrity=40 --failed=4 --regulars=bad"; do
		name=${ending%%:*}
		# shellcheck disable=SC2086 # the flags are meant to split into separate arguments
		output=$("$GODOT" --headless --path . --quit-after 120 -- --day=10 --seed=42 --scene=evaluation ${ending#*:} 2>&1)
		code=$?
		reason=""
		if [ "$code" -ne 0 ]; then
			reason="Godot exited with $code"
		elif echo "$output" | grep -Eq "$ERRORS"; then
			reason="errors in the output"
		elif ! echo "$output" | grep -q -- "-> evaluation"; then
			reason="never reached the evaluation"
		fi
		if [ -n "$reason" ]; then
			echo "smoke evaluation $name: FAIL ($reason)"
			echo "$output" | grep -E -A3 "$ERRORS" | head -40
			status=1
		else
			echo "smoke evaluation $name: PASS"
		fi
	done
	# The Quick Season (data/quick_season.json): each of its days, as a phone plays them, then its
	# evaluation. Its own seed, since that is the one every demo player gets.
	quick_days=$(python3 -I -c "import json; d = json.load(open('data/quick_season.json')); print(' '.join(str(n) for n in range(d['first_day'], d['last_day'] + 1)))") || {
		echo "smoke: could not read the day range from data/quick_season.json"
		exit 1
	}
	quick_seed=$(python3 -I -c "import json; print(int(json.load(open('data/quick_season.json'))['seed']))") || {
		echo "smoke: could not read the seed from data/quick_season.json"
		exit 1
	}
	for day in $quick_days; do
		case "$day" in
			'' | *[!0-9]*)
				echo "smoke quick day $day: FAIL (not a day number)"
				status=1
				continue
				;;
		esac
		output=$("$GODOT" --headless --path . --quit-after "$FRAMES" -- --quick --day="$day" --touch 2>&1)
		if [ $? -ne 0 ] || echo "$output" | grep -Eq "$ERRORS" || ! echo "$output" | grep -q "debug_jump: quick day $day seed $quick_seed -> window"; then
			echo "smoke quick day $day: FAIL"
			echo "$output" | grep -E -A3 "$ERRORS" | head -40
			status=1
		else
			echo "smoke quick day $day: PASS"
		fi
	done
	last_quick=${quick_days##* }
	output=$("$GODOT" --headless --path . --quit-after 120 -- --quick --day="$last_quick" --scene=evaluation 2>&1)
	if [ $? -ne 0 ] || echo "$output" | grep -Eq "$ERRORS" || ! echo "$output" | grep -q -- "-> evaluation"; then
		echo "smoke quick evaluation: FAIL"
		echo "$output" | grep -E -A3 "$ERRORS" | head -40
		status=1
	else
		echo "smoke quick evaluation: PASS"
	fi
fi
exit $status
