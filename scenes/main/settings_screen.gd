class_name SettingsScreen
extends Control
## The settings overlay, opened from the title screen or the pause menu. Controls music volume/mute,
## sound effects volume/mute, reduced motion, and screen shake. Changes take effect immediately and
## are saved to user://settings.json. Esc (or Android's Back button) or the Back button closes it.

signal closed

const STEP := 0.1
const ROW_BTN_HEIGHT := 48
const TOUCH_BTN_HEIGHT := 52

var _bgm_mute: Button
var _bgm_minus: Button
var _bgm_plus: Button
var _bgm_value: Label
var _sfx_mute: Button
var _sfx_minus: Button
var _sfx_plus: Button
var _sfx_value: Label
var _motion_btn: Button
var _shake_btn: Button


## Opens settings over `parent`, covering the whole 1280x720 screen. Works while paused.
static func open(parent: Node) -> SettingsScreen:
	var screen := SettingsScreen.new()
	screen.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(screen)
	screen.position = Vector2.ZERO
	screen.size = Vector2(1280, 720)
	return screen


func _ready() -> void:
	Settings.ensure_loaded()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.11, 0.16, 0.13, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var card := UiKit.card(UiKit.CREAM, 26, 6)
	card.position = Vector2(210, 56)
	card.size = Vector2(860, 608)
	add_child(card)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	card.add_child(layout)
	layout.add_child(UiKit.label("SETTINGS", 44, UiKit.GREEN))
	layout.add_child(_section_label("AUDIO"))
	var bgm_row := _volume_row("Music", _toggle_bgm, _step_bgm.bind(-STEP), _step_bgm.bind(STEP))
	_bgm_mute = bgm_row["mute"]
	_bgm_minus = bgm_row["minus"]
	_bgm_plus = bgm_row["plus"]
	_bgm_value = bgm_row["value"]
	layout.add_child(bgm_row["node"])
	var sfx_row := _volume_row("Sound effects", _toggle_sfx, _step_sfx.bind(-STEP), _step_sfx.bind(STEP))
	_sfx_mute = sfx_row["mute"]
	_sfx_minus = sfx_row["minus"]
	_sfx_plus = sfx_row["plus"]
	_sfx_value = sfx_row["value"]
	layout.add_child(sfx_row["node"])
	layout.add_child(_divider())
	layout.add_child(_section_label("COMFORT"))
	var motion_row := _toggle_row("Reduced motion", "Turns off screen shake, particles, and pop animations.", _toggle_motion)
	_motion_btn = motion_row["button"]
	layout.add_child(motion_row["node"])
	var shake_row := _toggle_row("Screen shake", "Small bump on stamps, wrong calls, and rush waves.", _toggle_shake)
	_shake_btn = shake_row["button"]
	layout.add_child(shake_row["node"])
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(spacer)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 16)
	layout.add_child(foot)
	var reset := UiKit.button("Reset defaults", UiKit.PAPER, UiKit.INK, 22)
	reset.custom_minimum_size = Vector2(200, _btn_height())
	reset.pressed.connect(_reset)
	foot.add_child(reset)
	var foot_spacer := Control.new()
	foot_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(foot_spacer)
	var back := UiKit.button("Esc  Back", UiKit.GOLD, UiKit.INK, 24)
	back.custom_minimum_size = Vector2(200, _btn_height())
	back.pressed.connect(close_screen)
	foot.add_child(back)
	_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		Sfx.play("click")
		close_screen()


func close_screen() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()


func _btn_height() -> int:
	return TOUCH_BTN_HEIGHT if UiKit.touch_mode() else ROW_BTN_HEIGHT


func _section_label(text: String) -> Label:
	var label := UiKit.label(text, 19, UiKit.MUTED)
	return label


func _divider() -> ColorRect:
	var line := ColorRect.new()
	line.color = UiKit.SOFT
	line.custom_minimum_size.y = 2
	return line


func _volume_row(title: String, on_mute: Callable, on_minus: Callable, on_plus: Callable) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label := UiKit.label(title, 24, UiKit.INK)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	var h := _btn_height()
	var mute := UiKit.button("On", UiKit.GREEN, UiKit.PAPER, 22)
	mute.custom_minimum_size = Vector2(104, h)
	mute.pressed.connect(on_mute)
	row.add_child(mute)
	var minus := UiKit.button("−", UiKit.PAPER, UiKit.INK, 26)
	minus.custom_minimum_size = Vector2(60, h)
	minus.pressed.connect(on_minus)
	row.add_child(minus)
	var value := UiKit.label("100%", 24, UiKit.INK, true)
	value.custom_minimum_size.x = 84
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(value)
	var plus := UiKit.button("+", UiKit.PAPER, UiKit.INK, 26)
	plus.custom_minimum_size = Vector2(60, h)
	plus.pressed.connect(on_plus)
	row.add_child(plus)
	return { "node": row, "mute": mute, "minus": minus, "plus": plus, "value": value }


func _toggle_row(title: String, desc: String, on_toggle: Callable) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 2)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	left.add_child(UiKit.label(title, 24, UiKit.INK))
	left.add_child(UiKit.wrapped(desc, 17, UiKit.MUTED))
	var button := UiKit.button("Off", UiKit.PAPER, UiKit.INK, 22)
	button.custom_minimum_size = Vector2(130, _btn_height())
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(on_toggle)
	row.add_child(button)
	return { "node": row, "button": button }


func _toggle_bgm() -> void:
	Settings.bgm_muted = not Settings.bgm_muted
	Settings.save_to()
	_refresh()


func _step_bgm(delta: float) -> void:
	Settings.bgm_volume = clampf(snappedf(Settings.bgm_volume + delta, 0.1), 0.0, 1.0)
	if Settings.bgm_volume > 0.0:
		Settings.bgm_muted = false
	Settings.save_to()
	_refresh()


func _toggle_sfx() -> void:
	Settings.sfx_muted = not Settings.sfx_muted
	Settings.save_to()
	if not Settings.sfx_muted:
		Sfx.play("click")
	_refresh()


func _step_sfx(delta: float) -> void:
	Settings.sfx_volume = clampf(snappedf(Settings.sfx_volume + delta, 0.1), 0.0, 1.0)
	if Settings.sfx_volume > 0.0:
		Settings.sfx_muted = false
	Settings.save_to()
	Sfx.play("click")
	_refresh()


func _toggle_motion() -> void:
	Settings.reduced_motion = not Settings.reduced_motion
	Settings.save_to()
	_refresh()


func _toggle_shake() -> void:
	Settings.screen_shake = not Settings.screen_shake
	Settings.save_to()
	_refresh()


func _reset() -> void:
	Settings.reset_defaults()
	Settings.save_to()
	Sfx.play("click")
	_refresh()


func _refresh() -> void:
	var bgm_off := Settings.bgm_muted or Settings.bgm_volume <= 0.001
	_bgm_mute.text = "Muted" if bgm_off else "On"
	_bgm_value.text = "%d%%" % roundi(Settings.bgm_volume * 100.0)
	_bgm_minus.disabled = Settings.bgm_volume <= 0.001
	_bgm_plus.disabled = Settings.bgm_volume >= 0.999

	var sfx_off := Settings.sfx_muted or Settings.sfx_volume <= 0.001
	_sfx_mute.text = "Muted" if sfx_off else "On"
	_sfx_value.text = "%d%%" % roundi(Settings.sfx_volume * 100.0)
	_sfx_minus.disabled = Settings.sfx_volume <= 0.001
	_sfx_plus.disabled = Settings.sfx_volume >= 0.999

	_motion_btn.text = "On" if Settings.reduced_motion else "Off"
	_shake_btn.text = "Off" if Settings.reduced_motion else ("On" if Settings.screen_shake else "Off")
	_shake_btn.disabled = Settings.reduced_motion
