extends SceneTree
## Run: godot --headless --path . --script res://tests/test_settings.gd
## Covers audio/comfort persistence in Settings, Sfx audio application, and SettingsScreen on PC
## and Android touch mode.

const TEST_PATH := "user://test_settings_screen.json"

var _failures: int = 0


func _initialize() -> void:
	await process_frame
	Settings._loaded = true
	_test_audio_persistence()
	_test_sfx_sync()
	await _test_settings_screen()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	Settings.reset_defaults()
	UiKit._touch = -1
	print("settings: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)


func _test_audio_persistence() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	Settings.reset_defaults()
	Settings.bgm_volume = 0.4
	Settings.sfx_volume = 0.7
	Settings.bgm_muted = true
	Settings.sfx_muted = true
	_check(Settings.save_to(TEST_PATH), "audio settings save")
	Settings.reset_defaults()
	_check(Settings.load_from(TEST_PATH), "audio settings load")
	_check(is_equal_approx(Settings.bgm_volume, 0.4), "bgm_volume round-trips")
	_check(is_equal_approx(Settings.sfx_volume, 0.7), "sfx_volume round-trips")
	_check(Settings.bgm_muted and Settings.sfx_muted, "mute flags round-trip")
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string('{"bgm_volume": 99, "sfx_volume": -5, "bgm_muted": "yes"}')
	file.close()
	Settings.load_from(TEST_PATH)
	_check(is_equal_approx(Settings.bgm_volume, 1.0), "bgm_volume clamps to 1.0")
	_check(is_equal_approx(Settings.sfx_volume, 0.0), "sfx_volume clamps to 0.0")
	_check(not Settings.bgm_muted, "invalid mute type falls back to false")


func _test_sfx_sync() -> void:
	Settings.reset_defaults()
	_check(not Sfx.bgm_muted and not Sfx.sfx_muted, "defaults unmute bgm and sfx")
	Settings.bgm_muted = true
	Settings.apply_audio()
	_check(Sfx.bgm_muted, "muting music updates Sfx.bgm_muted")
	Settings.bgm_muted = false
	Settings.bgm_volume = 0.0
	Settings.apply_audio()
	_check(Sfx.bgm_muted, "0% music volume mutes Sfx.bgm_muted")
	Settings.reset_defaults()


func _test_settings_screen() -> void:
	for touch: int in [0, 1]:
		UiKit._touch = touch
		var host := Control.new()
		root.add_child(host)
		var screen := SettingsScreen.open(host)
		await process_frame
		var closed := [false]
		screen.closed.connect(func() -> void: closed[0] = true)
		for pressed: bool in [true, false]:
			var key := InputEventKey.new()
			key.keycode = KEY_ESCAPE
			key.physical_keycode = KEY_ESCAPE
			key.pressed = pressed
			Input.parse_input_event(key)
		await process_frame
		_check(closed[0], "Esc / Android Back closes SettingsScreen (touch=%d)" % touch)
		host.queue_free()
		await process_frame
