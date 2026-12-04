class_name CreditsScreen
extends Control
## The credits, opened over the title screen: the team with their portraits, every asset's source
## and license, and the special thanks. The text lives in data/credits.json; a new font, sound or
## piece of art needs its line there. The list scrolls (wheel, drag, or the arrow keys); Esc, Enter
## or the button closes it.

signal closed

const SCROLL_STEP := 60
const FACE_SIZE := 110.0
const WHAT_WIDTH := 390.0
const BY_WIDTH := 350.0


## Opens the credits over `parent`, covering the whole 1280x720 screen.
static func open(parent: Node) -> CreditsScreen:
	var screen := CreditsScreen.new()
	parent.add_child(screen)
	screen.position = Vector2.ZERO
	screen.size = Vector2(1280, 720)
	return screen


var _data: Dictionary
var _scroll: ScrollContainer


func _ready() -> void:
	_data = GameData.json("credits")
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.11, 0.16, 0.13, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var card := UiKit.card(UiKit.CREAM, 22, 6)
	card.position = Vector2(110, 40)
	card.size = Vector2(1060, 640)
	add_child(card)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	card.add_child(layout)
	layout.add_child(UiKit.label(_data["title"], 44, UiKit.GREEN))
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(_scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 14)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(list)
	_add_team(list)
	list.add_child(_divider())
	_add_assets(list)
	list.add_child(_divider())
	_add_thanks(list)
	var close := UiKit.button(_data["close"], UiKit.GOLD, UiKit.INK, 22)
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.pressed.connect(close_screen)
	layout.add_child(close)


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed:
		return
	var step := 0
	match event.keycode:
		KEY_DOWN:
			step = SCROLL_STEP
		KEY_UP:
			step = -SCROLL_STEP
		KEY_PAGEDOWN:
			step = int(_scroll.size.y)
		KEY_PAGEUP:
			step = -int(_scroll.size.y)
	if step != 0:
		get_viewport().set_input_as_handled()
		_scroll.scroll_vertical += step
	elif not event.echo and event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		get_viewport().set_input_as_handled()
		close_screen()


func close_screen() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()


## The three of us, each with the portrait from the splash screen.
func _add_team(list: VBoxContainer) -> void:
	list.add_child(_heading(_data["team_heading"]))
	var team := HBoxContainer.new()
	team.add_theme_constant_override("separation", 24)
	list.add_child(team)
	var faces: Dictionary = {}
	for member: Dictionary in PortraitGen.data()["team"]:
		faces[member["name"]] = member
	for person: Dictionary in _data["team"]:
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 4)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		team.add_child(column)
		if faces.has(person["name"]):
			var frame := UiKit.portrait_frame(faces[person["name"]], FACE_SIZE, UiKit.GOLD, UiKit.GREEN, 3)
			frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			column.add_child(frame)
		column.add_child(UiKit.label(person["name"], 28))
		column.add_child(UiKit.label(person["role"], 19, UiKit.GREEN))
		var detail := UiKit.wrapped(person["detail"], 16, UiKit.MUTED)
		detail.custom_minimum_size.x = 260
		column.add_child(detail)


## One row per asset: what it is, who made it (and where it's from), and its license as a tag,
## green for our own work and gold for everything we borrowed.
func _add_assets(list: VBoxContainer) -> void:
	list.add_child(_heading(_data["assets_heading"]))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 10)
	list.add_child(grid)
	var columns: Array = _data["asset_columns"]
	for i in columns.size():
		var header := UiKit.label(columns[i], 16, UiKit.MUTED)
		header.uppercase = true
		grid.add_child(header)
	for asset: Dictionary in _data["assets"]:
		var what := UiKit.wrapped(asset["what"], 19)
		what.custom_minimum_size.x = WHAT_WIDTH
		what.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		grid.add_child(what)
		var by := VBoxContainer.new()
		by.add_theme_constant_override("separation", 0)
		by.custom_minimum_size.x = BY_WIDTH
		by.add_child(UiKit.wrapped(asset["by"], 17, Color("#3a463e")))
		if asset.has("source"):
			by.add_child(UiKit.wrapped(asset["source"], 14, UiKit.MUTED))
		grid.add_child(by)
		grid.add_child(_license_tag(asset["license"]))


func _license_tag(text: String) -> Control:
	var own := text.begins_with("Original")
	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", UiKit.box(UiKit.GREEN if own else UiKit.GOLD_PALE, 2, UiKit.GREEN_DARK if own else UiKit.GOLD_DARK, 0, 4))
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	tag.add_child(UiKit.label(text, 15, UiKit.PAPER if own else UiKit.INK))
	return tag


func _add_thanks(list: VBoxContainer) -> void:
	list.add_child(_heading(_data["thanks_heading"]))
	for text: String in _data["thanks"]:
		var line := UiKit.wrapped(text, 24, UiKit.GREEN)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(line)


func _heading(text: String) -> Label:
	return UiKit.label(text, 28, UiKit.GOLD_DARK)


func _divider() -> ColorRect:
	var line := ColorRect.new()
	line.color = UiKit.SOFT
	line.custom_minimum_size.y = 3
	return line
