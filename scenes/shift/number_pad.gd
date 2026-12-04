class_name NumberPad
extends PanelContainer
## An on-screen number pad for touch screens, which have no keyboard (the phone's own keyboard would
## cover half the window). It types into a LineEdit as if the keys were pressed: each key emits the
## field's own text_changed, and OK emits text_submitted, so the tool that owns the field keeps
## its own checks unchanged. Used by the reset tool, the change tool and the ISMIS ID search.

## It went away (Close, or the screen it typed into moved on).
signal closed

const KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "DEL", "0", "OK"]
## Big enough for a thumb on a phone held sideways (one design pixel is about 0.09 mm there).
const KEY_SIZE := Vector2(84, 76)
const GAP := 8

var _field: LineEdit
var _closable: bool = false
var _key_size: Vector2 = KEY_SIZE


## A pad typing into field, placed at a screen position (it floats above its parent's layout, so
## its owner closes it before anything opens over it). A closable pad has a Close key; it stays
## open after OK, so a wrong number can be typed again.
static func attach(parent: Control, field: LineEdit, at: Vector2, closable: bool = false, key_size: Vector2 = KEY_SIZE) -> NumberPad:
	var pad := NumberPad.new()
	pad._field = field
	pad._closable = closable
	pad._key_size = key_size
	pad.top_level = true
	pad.position = at
	parent.add_child(pad)
	pad._build()
	# The pad replaces the phone's keyboard, which would otherwise pop up over the window.
	field.virtual_keyboard_enabled = false
	return pad


func _build() -> void:
	add_theme_stylebox_override("panel", UiKit.box(UiKit.CREAM, 4, UiKit.INK, 5, 12))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	add_child(list)
	if _closable:
		var close := UiKit.button("Close", UiKit.PAPER, UiKit.INK, 22)
		close.custom_minimum_size.y = 52
		close.pressed.connect(close_pad)
		list.add_child(close)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	list.add_child(grid)
	for key: String in KEYS:
		var bg := UiKit.GREEN if key == "OK" else UiKit.PAPER
		var button := UiKit.button(key, bg, Color("#f3efe2") if key == "OK" else UiKit.INK, 26)
		button.custom_minimum_size = _key_size
		button.pressed.connect(press.bind(key))
		grid.add_child(button)


## One key: a digit (if the field has room), DEL for the last digit, or OK to submit.
func press(key: String) -> void:
	if _field == null or not is_instance_valid(_field):
		return
	if key == "OK":
		var text := _field.text
		_field.text_submitted.emit(text)
		return
	# A wrong number comes back selected (the tools select it so typing replaces it): the first key
	# clears it, as typing would.
	var replace := _field.has_selection() and _field.get_selected_text() == _field.text
	if key == "DEL":
		if _field.text.is_empty():
			return
		_field.text = "" if replace else _field.text.left(-1)
	elif replace:
		_field.text = key
	elif _field.max_length <= 0 or _field.text.length() < _field.max_length:
		_field.text += key
	else:
		return
	_field.caret_column = _field.text.length()
	_field.text_changed.emit(_field.text)


## Closes the pad once. OK can close it twice in one go (a search that finds the record rebuilds
## the screen, which closes the pad first), and the field may already be leaving the screen.
func close_pad() -> void:
	if is_queued_for_deletion():
		return
	if _field != null and is_instance_valid(_field) and _field.is_inside_tree():
		_field.release_focus()
	closed.emit()
	queue_free()
