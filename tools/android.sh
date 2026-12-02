#!/bin/sh
# Builds the Android APK and, with "install", puts it on a phone plugged in over USB.
#   sh tools/android.sh            debug APK at build/android/campus-duty-debug.apk
#   sh tools/android.sh install    the same, then installs it on the connected phone
# Needs Godot's Android export templates and its Android SDK and Java paths set once in
# Editor Settings > Export > Android (see README, "On an Android phone").
# Set GODOT if Godot isn't at the default macOS path. adb is taken from ADB, then the default
# macOS SDK, then the PATH. With several phones plugged in, set ANDROID_SERIAL to one of them.
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
ADB="${ADB:-$HOME/Library/Android/sdk/platform-tools/adb}"
APK="build/android/campus-duty-debug.apk"
cd "$(dirname "$0")/.." || exit 1

if [ ! -x "$GODOT" ]; then
	echo "android: Godot not found at $GODOT (set GODOT)"
	exit 1
fi

mkdir -p build/android
rm -f "$APK"
status=0
output=$("$GODOT" --headless --path . --export-debug "Android" "$APK" 2>&1) || status=$?
if [ "$status" -ne 0 ] || [ ! -f "$APK" ]; then
	echo "android: export failed (Godot exited with $status). Godot said:"
	# Godot lists the reasons on the lines after its ERROR line, so show the end of its output.
	echo "$output" | grep -v '^ADDING' | tail -25
	exit 1
fi
echo "android: built $APK"

if [ "$1" = "install" ]; then
	if [ ! -x "$ADB" ]; then
		ADB=$(command -v adb) || {
			echo "android: adb not found (set ADB to the adb in your Android SDK's platform-tools)"
			exit 1
		}
	fi
	devices=$("$ADB" devices | grep -c 'device$')
	if [ "$devices" -eq 0 ]; then
		echo "android: no phone found. Plug it in, turn on USB debugging and accept the prompt on the phone."
		exit 1
	fi
	if [ "$devices" -gt 1 ] && [ -z "$ANDROID_SERIAL" ]; then
		echo "android: $devices phones found. Pick one with ANDROID_SERIAL=<serial> (see adb devices)."
		exit 1
	fi
	"$ADB" install -r "$APK" || {
		echo "android: install failed. If it says INSTALL_FAILED_UPDATE_INCOMPATIBLE, another computer built the copy on this phone: uninstall Campus Duty first (this deletes its saves)."
		exit 1
	}
	echo "android: installed. Open Campus Duty on the phone."
fi
