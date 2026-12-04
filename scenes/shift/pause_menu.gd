class_name PauseMenu
extends Control
## S5: Esc pauses the shift (the Pause button or Back on a phone). The clock stops; the player can
## resume, check the rulebook, restart the day, go back to the title (the shift isn't saved; the
## day starts over from Continue) or quit.

signal resumed

var _shift: ShiftState
var _book: Rulebook
var _motion_button: Button
var _shake_button: Button
## On a phone: the button waiting for its second tap, and every button's own label to go back to.
var _armed: Button
var _labels: Dictionary = {}


static func open(parent: Control, shift: ShiftState) -> PauseMenu:
	var menu := PauseMenu.new()
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu._build(shift)
	menu.get_tree().paused = true
	return menu


func _build(shift: ShiftState) -> void:
	_shift = shift
	var dim := ColorRect.new()
	dim.color = Color(0.11, 0.16, 0.13, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.position = Vector2(250, 130)
	add_child(row)
	var menu := UiKit.card(UiKit.CREAM, 22, 6)
	menu.custom_minimum_size = Vector2(380, 0)
	row.add_child(menu)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)
	menu.add_child(list)
	list.add_child(UiKit.label("PAUSED", 44, UiKit.GREEN))
	list.add_child(UiKit.wrapped("The clock is stopped. The line is frozen mid-sigh.", 17, UiKit.MUTED))
	# The last three end the shift. On a phone a stray thumb could hit one, so they ask for a second
	# tap (like Delete on the save slots); a PC click acts at once, as before.
	for item: Array in [["Esc  Resume", _resume, UiKit.GREEN, Color("#f3efe2"), ""], ["Tab  Rulebook", _open_rulebook, UiKit.PAPER, UiKit.INK, ""], ["Restart day", _restart, UiKit.PAPER, UiKit.INK, "Tap again to restart the day"], ["Back to title", _to_title, UiKit.PAPER, UiKit.INK, "Tap again to leave the shift"], ["Quit game", _quit, UiKit.PAPER, UiKit.INK, "Tap again to quit"]]:
		var button := UiKit.button(item[0], item[2], item[3], 22)
		if UiKit.touch_mode():
			button.custom_minimum_size.y = 52
		var action: Callable = item[1]
		var confirm: String = item[4]
		if confirm != "" and UiKit.touch_mode():
			button.pressed.connect(_confirm_then.bind(button, confirm, action))
		else:
			button.pressed.connect(func() -> void:
				_disarm()
				action.call())
		list.add_child(button)
		_labels[button] = button.text
	# Comfort settings, until the settings screen exists. They take effect at once and are saved.
	Settings.ensure_loaded()
	_motion_button = UiKit.button("", UiKit.PAPER, UiKit.INK, 20)
	_motion_button.pressed.connect(_toggle_motion)
	list.add_child(_motion_button)
	_shake_button = UiKit.button("", UiKit.PAPER, UiKit.INK, 20)
	_shake_button.pressed.connect(_toggle_shake)
	list.add_child(_shake_button)
	_show_settings()
	var stats := UiKit.card(UiKit.CREAM, 22, 6)
	stats.custom_minimum_size = Vector2(380, 0)
	row.add_child(stats)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 10)
	stats.add_child(info)
	info.add_child(UiKit.label("Day %d so far" % shift.day, 26))
	var summary := shift.summary()
	for line: Array in [["Served", "%d / %d" % [summary["served"], summary["total"]]], ["Correct calls", str(summary["correct"])], ["Wrong calls", str(summary["mistakes"])], ["Weighted accuracy", "%d%%" % roundi(summary["weighted_accuracy"] * 100.0) if summary["decisions"] > 0 else "—"]]:
		var entry := HBoxContainer.new()
		var caption := UiKit.label(line[0], 20, Color("#3a463e"))
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry.add_child(caption)
		entry.add_child(UiKit.label(line[1], 22))
		info.add_child(entry)
	info.add_child(UiKit.label("On track for", 18, UiKit.MUTED))
	var stars := StarRow.new()
	stars.star_size = 36.0
	stars.filled = Scoring.projected(summary)
	info.add_child(stars)
	var rules: Array = GameData.day(shift.day)["rules"]
	info.add_child(UiKit.wrapped("Today's new rule: %s" % UiKit.say(rules[0]), 16, UiKit.GOLD_DARK))


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or _book != null:
		return
	get_viewport().set_input_as_handled()
	if event.keycode == KEY_ESCAPE:
		_resume()
	elif event.keycode == KEY_TAB:
		_open_rulebook()
	elif event.keycode == KEY_M:
		Sfx.play("click")
		_toggle_motion()
	elif event.keycode == KEY_S and not _shake_button.disabled:
		Sfx.play("click")
		_toggle_shake()


func _toggle_motion() -> void:
	_disarm()
	Settings.reduced_motion = not Settings.reduced_motion
	Settings.save_to()
	_show_settings()


func _toggle_shake() -> void:
	_disarm()
	Settings.screen_shake = not Settings.screen_shake
	Settings.save_to()
	_show_settings()


## Screen shake is greyed out while reduced motion is on, since reduced motion already stops it.
func _show_settings() -> void:
	_motion_button.text = UiKit.keys("M  Reduced motion: %s" % ("On" if Settings.reduced_motion else "Off"))
	_shake_button.text = UiKit.keys("S  Screen shake: Off (reduced motion)" if Settings.reduced_motion \
			else "S  Screen shake: %s" % ("On" if Settings.screen_shake else "Off"))
	_shake_button.disabled = Settings.reduced_motion


func _open_rulebook() -> void:
	if _book != null:
		return
	_book = Rulebook.open(self, _shift.day)
	_book.closed.connect(func() -> void: _book = null)


func _resume() -> void:
	get_tree().paused = false
	resumed.emit()
	queue_free()


func _restart() -> void:
	get_tree().paused = false
	GameState.go_to("memo")


## First tap: the button asks to be tapped again. Second tap on the same button: it acts. Any other
## button in between takes the question back.
func _confirm_then(button: Button, question: String, action: Callable) -> void:
	if _armed == button:
		_disarm()
		action.call()
		return
	_disarm()
	_armed = button
	button.text = question


func _disarm() -> void:
	if _armed != null and is_instance_valid(_armed):
		_armed.text = _labels.get(_armed, _armed.text)
	_armed = null


## Leaves the shift for the title, say to hand the phone to the next player.
func _to_title() -> void:
	get_tree().paused = false
	GameState.go_to("title")


func _quit() -> void:
	get_tree().quit()
