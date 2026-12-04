extends SceneTree
## Run: godot --headless --path . --script res://tests/test_touch.gd
##
## The phone controls: key names dropped from labels only on a touch screen, the number pad that
## stands in for the keyboard, the tools that use it, and the Back button not quitting.

var _failures: int = 0


## _initialize, not _init, and one frame in: focus only works once the tree is running.
func _initialize() -> void:
	await process_frame
	_test_keys_only_change_on_touch()
	_test_number_pad_types_like_a_keyboard()
	_test_closable_pad_goes_after_ok()
	_test_reset_tool_on_touch()
	_test_change_tool_on_touch()
	await _test_back_never_quits()
	_test_tutorial_says_tap_on_touch()
	UiKit._touch = -1
	print("touch: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)


func _test_keys_only_change_on_touch() -> void:
	var labels := {
		"Esc  Back": "Back",
		"1  Approve": "Approve",
		"Space  Hand back": "Hand back",
		"N  Call next student": "Call next student",
		"Enter  Move to IT 312-A": "Move to IT 312-A",
		"M  Reduced motion: On": "Reduced motion: On",
		"Close · Tab": "Close",
		"Restart day": "Restart day",
		"1 Rules": "1 Rules",
		"Day 3 · Open market": "Day 3 · Open market",
	}
	UiKit._touch = 0
	for text: String in labels:
		_check(UiKit.keys(text) == text, "on a PC \"%s\" stays as it is" % text)
	var pc_button := UiKit.button("Esc  Back")
	_check(pc_button.text == "Esc  Back", "a PC button keeps its key name")
	pc_button.free()
	UiKit._touch = 1
	for text: String in labels:
		_check(UiKit.keys(text) == labels[text], "on a touch screen \"%s\" reads \"%s\" (got \"%s\")" % [text, labels[text], UiKit.keys(text)])
	var touch_button := UiKit.button("Esc  Back")
	_check(touch_button.text == "Back", "a touch button drops its key name")
	touch_button.free()


func _test_number_pad_types_like_a_keyboard() -> void:
	UiKit._touch = 1
	var host := Control.new()
	root.add_child(host)
	var field := LineEdit.new()
	field.max_length = 4
	host.add_child(field)
	var changes: Array = []
	var submits: Array = []
	field.text_changed.connect(func(text: String) -> void: changes.append(text))
	field.text_submitted.connect(func(text: String) -> void: submits.append(text))
	var pad := NumberPad.attach(host, field, Vector2(10, 10))
	_check(not field.virtual_keyboard_enabled, "the phone keyboard is off while the pad types")
	for key: String in ["1", "2", "DEL", "3"]:
		pad.press(key)
	_check(field.text == "13", "digits and DEL type into the box (got %s)" % field.text)
	_check(changes == ["1", "12", "1", "13"], "each key fires the box's own text_changed (got %s)" % [changes])
	for key: String in ["4", "5", "6"]:
		pad.press(key)
	_check(field.text == "1345", "the pad stops at the box's max length (got %s)" % field.text)
	for i in 6:
		pad.press("DEL")
	_check(field.text == "" and changes[-1] == "", "DEL on an empty box does nothing more")
	field.text = "2024"
	pad.press("OK")
	_check(submits == ["2024"], "OK submits the box like Enter (got %s)" % [submits])
	_check(not pad.is_queued_for_deletion(), "a tool's pad stays after OK")
	host.free()


## The ID search pad: OK keeps it open (a wrong number is typed again over the selection); it closes
## once, even when the search that found the record already took the box off the screen.
func _test_closable_pad_goes_after_ok() -> void:
	UiKit._touch = 1
	var host := Control.new()
	root.add_child(host)
	var field := LineEdit.new()
	field.max_length = 8
	host.add_child(field)
	var pad := NumberPad.attach(host, field, Vector2.ZERO, true)
	var closed := [0]
	pad.closed.connect(func() -> void: closed[0] += 1)
	for digit: String in "12345678":
		pad.press(digit)
	# A wrong number: the search selects it so the next key starts over.
	field.text_submitted.connect(func(_text: String) -> void: field.select_all(), CONNECT_ONE_SHOT)
	pad.press("OK")
	_check(closed[0] == 0 and not pad.is_queued_for_deletion(), "the search pad stays open after a wrong number")
	pad.press("9")
	_check(field.text == "9", "a key after a wrong number replaces it, even in a full box (got %s)" % field.text)
	# The right number: the screen moves on and takes the box (and the pad) with it.
	field.text_submitted.connect(func(_text: String) -> void:
		pad.close_pad()
		field.get_parent().remove_child(field), CONNECT_ONE_SHOT)
	pad.press("OK")
	pad.close_pad()
	_check(closed[0] == 1 and pad.is_queued_for_deletion(), "the pad closes once, after the box has gone (got %d)" % closed[0])
	field.free()
	host.free()


func _pad_in(node: Node) -> NumberPad:
	for child: Node in node.get_children():
		if child is NumberPad:
			return child
	return null


func _test_reset_tool_on_touch() -> void:
	var student := _student_with_visit(5, "first_year")
	_check(not student.is_empty(), "day 5 makes a first-year student")
	if student.is_empty():
		return
	var host := Control.new()
	root.add_child(host)
	UiKit._touch = 0
	var pc_tool := ResetTool.open(host, student)
	_check(_pad_in(pc_tool) == null, "on a PC the reset tool has no number pad")
	pc_tool.free()
	UiKit._touch = 1
	var tool := ResetTool.open(host, student)
	var pad := _pad_in(tool)
	_check(pad != null, "on a touch screen the reset tool has a number pad")
	if pad != null:
		for digit: String in str(student["record"]["id_number"]):
			pad.press(digit)
		pad.press("OK")
		_check(tool._found, "typing the student's number on the pad and OK finds the account")
	host.free()


func _test_change_tool_on_touch() -> void:
	var student := _student_with_visit(10, "tuition_payment")
	_check(not student.is_empty(), "day 10 makes a paying student")
	if student.is_empty():
		return
	UiKit._touch = 1
	var host := Control.new()
	root.add_child(host)
	var tool := ChangeTool.open(host, student)
	var given: Array = []
	tool.given.connect(func(change: int) -> void: given.append(change))
	var pad := _pad_in(tool)
	_check(pad != null, "on a touch screen the change tool has a number pad")
	if pad != null:
		for digit: String in ["2", "5", "0"]:
			pad.press(digit)
		pad.press("OK")
		_check(given == [250], "the pad's OK hands over the typed change (got %s)" % [given])
	host.free()


## Records the keys that reach the bottom of the input chain, even while the game is paused.
class KeyListener extends Node:
	var seen: Array = []

	func _unhandled_key_input(event: InputEvent) -> void:
		seen.append([event.keycode, event.pressed])


func _test_back_never_quits() -> void:
	_check(ProjectSettings.get_setting("application/config/quit_on_go_back", true) == false, "the phone's Back button doesn't quit the game")
	# Back works like Esc: the game state turns the request into an Esc press and release, which
	# reaches the screens even with the game paused (the pause menu listens for it).
	var listener := KeyListener.new()
	listener.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(listener)
	var game_state: Node = load("res://scripts/autoload/game_state.gd").new()
	root.add_child(game_state)
	paused = true
	game_state.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	await process_frame
	paused = false
	_check(listener.seen == [[KEY_ESCAPE, true], [KEY_ESCAPE, false]], "Back sends one Esc press and release (got %s)" % [listener.seen])
	listener.free()
	game_state.free()


## Ma'am Lorna's Day 1 prompts on a phone talk about taps, never keys, and every keyboard prompt has
## a touch one, so a new prompt Torcy adds to onboarding fails here until it gets a tap version.
func _test_tutorial_says_tap_on_touch() -> void:
	var events: Dictionary = GameData.json("events")
	var keyboard: Dictionary = events["onboarding"]
	var touch: Dictionary = events.get("onboarding_touch", {})
	var key_words := RegEx.create_from_string("\\b(press|pressing|Space|Tab|Esc|Enter)\\b|\\([A-Z0-9]\\)")
	for id: String in keyboard:
		_check(touch.has(id), "onboarding prompt %s has a touch version" % id)
		_check(key_words.search(str(touch.get(id, ""))) == null, "the touch prompt %s names no keys" % id)
	var student := { "day": 1, "onboarding_step": "clean_approve" }
	_check(ShiftEvents.onboarding_banner(student, "called") == keyboard["welcome"], "on a PC Day 1 opens with the keyboard welcome")
	_check(ShiftEvents.onboarding_banner(student, "called", true) == touch["welcome"], "on a phone Day 1 opens with the touch welcome")
	_check(ShiftEvents.onboarding_banner({ "day": 2 }, "called", true) == "", "no prompts after Day 1 on a phone either")
	UiKit._touch = 0
	_check(UiKit.tap("Click a field") == "Click a field", "a PC keeps \"click\"")
	UiKit._touch = 1
	_check(UiKit.tap("Click a field, then click the other") == "Tap a field, then tap the other", "a phone says \"tap\"")
	_check(UiKit.tap("You clicked it") == "You clicked it", "only the word \"click\" changes, not \"clicked\"")
	# Every rule and handbook entry that names a key or says click has a touch version that doesn't,
	# and that's what a phone shows. A new rule Torcy writes with a key in it fails here.
	var entries: Array = []
	var days: Dictionary = GameData.json("days")
	for number in range(int(days["first_day"]), int(days["last_day"]) + 1):
		entries.append_array(GameData.day(number)["rules"])
	for topic: Dictionary in GameData.json("rulebook")["topics"]:
		entries.append_array(topic["entries"])
	var keyish := RegEx.create_from_string("\\b(press|Space|Tab|Esc|Enter|[Cc]lick)\\b|\\([0-9]\\)")
	for entry: Dictionary in entries:
		if keyish.search(str(entry["text"])) == null:
			continue
		_check(entry.has("text_touch"), "\"%s\" has a text_touch version" % entry["text"])
		_check(keyish.search(str(entry.get("text_touch", ""))) == null, "the touch version of \"%s\" names no keys" % entry["text"])
		_check(UiKit.say(entry) == str(entry.get("text_touch", "")), "a phone shows the touch version")
	UiKit._touch = 0
	_check(UiKit.say({ "text": "Press S", "text_touch": "Tap" }) == "Press S", "a PC shows the keyboard text")
	UiKit._touch = 1
	var saves: Dictionary = GameData.json("saves")
	_check(UiKit.say(saves, "keys") == "" and not UiKit.say(saves, "confirm_delete").contains("Del"), "the save slots show no key line on a phone")


func _student_with_visit(day: int, visit: String) -> Dictionary:
	for seed_value in range(1, 200):
		var student := StudentGen.make(seed_value, day)
		if student["visit"] == visit:
			return student
	return {}
