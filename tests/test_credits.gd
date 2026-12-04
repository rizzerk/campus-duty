extends SceneTree
## Run: godot --headless --path . --script res://tests/test_credits.gd
##
## The credits (data/credits.json, shown by CreditsScreen): every font in fonts/ is credited with
## its license file alongside, every asset line names a maker and a license, the special thanks
## are there, and the screen opens and closes.

var _failures: int = 0


func _initialize() -> void:
	await process_frame
	_test_every_font_is_credited()
	_test_every_asset_has_a_maker_and_license()
	_test_special_thanks()
	_test_team_have_portraits()
	await _test_screen_opens_and_closes()
	print("credits: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)


## Every font file ships with its OFL text, and the copyright line's project name is credited.
func _test_every_font_is_credited() -> void:
	var makers: Array = []
	for asset: Dictionary in GameData.json("credits")["assets"]:
		makers.append(asset["by"])
	for file: String in DirAccess.get_files_at("res://fonts"):
		if not file.ends_with(".ttf"):
			continue
		var family := file.get_basename().get_slice("-", 0)
		var license_path := "res://fonts/%s-OFL.txt" % family
		_check(FileAccess.file_exists(license_path), "%s has its license at %s" % [file, license_path])
		if not FileAccess.file_exists(license_path):
			continue
		# "Copyright 2023 The Soft Type Project Authors (https://...)"
		var holder := RegEx.create_from_string("^Copyright [0-9-]+ (.+?) \\(")
		var found := holder.search(FileAccess.get_file_as_string(license_path))
		_check(found != null, "%s starts with a copyright line" % license_path)
		if found != null:
			_check(makers.has(found.get_string(1)), "%s's copyright holder \"%s\" is in data/credits.json" % [file, found.get_string(1)])


func _test_every_asset_has_a_maker_and_license() -> void:
	var assets: Array = GameData.json("credits")["assets"]
	_check(assets.size() > 0, "credits list some assets")
	for asset: Dictionary in assets:
		for key: String in ["what", "by", "license"]:
			_check(String(asset.get(key, "")).strip_edges() != "", "asset %s has a \"%s\"" % [asset.get("what", "?"), key])


func _test_special_thanks() -> void:
	var thanks := "\n".join(GameData.json("credits")["thanks"])
	_check(thanks.contains("Game Development instructor"), "the thanks include our Game Development instructor")
	_check(thanks.contains("Carolinian") and thanks.contains("enrollment line"), "the thanks include every Carolinian in the enrollment line")


func _test_team_have_portraits() -> void:
	var faces: Array = []
	for member: Dictionary in PortraitGen.data()["team"]:
		faces.append(member["name"])
	for person: Dictionary in GameData.json("credits")["team"]:
		_check(faces.has(person["name"]), "%s has a portrait in data/portrait_parts.json" % person["name"])


func _test_screen_opens_and_closes() -> void:
	var host := Control.new()
	root.add_child(host)
	var screen := CreditsScreen.open(host)
	var closed := [false]
	screen.closed.connect(func() -> void: closed[0] = true)
	await process_frame
	_check(screen.get_child_count() > 0, "the credits screen builds")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	screen._unhandled_key_input(escape)
	_check(closed[0], "Esc closes the credits")
	await process_frame
	host.free()
