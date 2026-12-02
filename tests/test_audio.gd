extends SceneTree
## Run: godot --headless --path . --script res://tests/test_audio.gd
##
## Sfx reads the raw .wav files (AudioStreamWAV.load_from_file), and an export only carries a
## file's raw bytes when its importer is "keep". With the usual wav importer the game is silent
## outside the editor (Android, desktop exports), while every test here still passes, so this
## checks the import settings themselves.

var _failures: int = 0


func _init() -> void:
	_test_every_sound_is_kept_as_is()
	_test_every_sound_loads()
	print("audio: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)


func _test_every_sound_is_kept_as_is() -> void:
	var paths: Array = []
	for id: String in Sfx.SOUND_IDS:
		paths.append(Sfx._path(id))
	for id: String in Sfx.BGM_IDS:
		paths.append(Sfx._bgm_path(id))
	for path: String in paths:
		var settings := ConfigFile.new()
		var loaded := settings.load(path + ".import") == OK
		_check(loaded, "%s has an .import file" % path)
		if loaded:
			var importer := str(settings.get_value("remap", "importer", ""))
			_check(importer == "keep", "%s must use the \"Keep File (exported as is)\" importer, found \"%s\" (exports would have no sound)" % [path, importer])
	# Every .wav in audio/ is one the game plays, so none can slip in with another importer.
	for folder: String in ["res://audio/sfx", "res://audio/bgm"]:
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".wav"):
				_check(paths.has(folder.path_join(file)), "%s/%s is listed in Sfx" % [folder, file])


func _test_every_sound_loads() -> void:
	for id: String in Sfx.SOUND_IDS:
		_check(Sfx.has_sound(id) and Sfx.stream(id) != null, "sound %s loads" % id)
	for id: String in Sfx.BGM_IDS:
		_check(Sfx.has_bgm(id) and Sfx.bgm_stream(id) != null, "music %s loads" % id)
