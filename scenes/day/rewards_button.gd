class_name RewardsButton
extends Control
## The Rewards button on the screens before a shift (calendar, memo, Freedom Wall): its name and
## the stars left to spend. A red dot shows when something on the list can be bought.
## A click or R opens the Rewards pop-up (RewardsPopup) over the screen it sits on. In a debug
## build, `-- --rewards` opens it once on the first screen that has the button.

const DOT_SIZE := 22.0

## --rewards opens the pop-up only once per run, not again on every screen after it.
static var _debug_opened: bool = false

var _host: Control
var _button: Button
var _count: Label
var _dot: Panel
var _popup: RewardsPopup


## A Rewards button whose pop-up opens over host. size is its smallest size (a container may
## stretch it).
static func make(host: Control, min_size: Vector2 = Vector2(0, 52)) -> RewardsButton:
	var node := RewardsButton.new()
	node._host = host
	node.custom_minimum_size = min_size
	node._build()
	return node


## One filled star, as an icon next to a number.
static func star(star_size: float) -> StarRow:
	var icon := StarRow.new()
	icon.total = 1
	icon.filled = 1
	icon.star_size = star_size
	icon.gap = 0.0
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


## An upgrade's picture from art/upgrades/, or null if it has none.
static func art(upgrade: Dictionary) -> Texture2D:
	var path := "res://art/upgrades/%s.png" % upgrade.get("art", upgrade["id"])
	return load(path) if ResourceLoader.exists(path) else null


func _build() -> void:
	var text: Dictionary = GameData.json("upgrades")["screen"]
	_button = UiKit.button("", UiKit.GOLD, UiKit.INK, 22)
	_button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_button.pressed.connect(open)
	add_child(_button)
	var inside := MarginContainer.new()
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inside.add_theme_constant_override("margin_left", 16)
	inside.add_theme_constant_override("margin_right", 12)
	inside.add_theme_constant_override("margin_bottom", 3)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button.add_child(inside)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(row)
	var name_label := UiKit.label(UiKit.keys(text["button"]), 22, UiKit.INK)
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	# The stars left, on a little cream pill.
	var pill := PanelContainer.new()
	var pill_style := UiKit.box(UiKit.CREAM, 2, UiKit.INK, 0, 0)
	pill_style.set_corner_radius_all(12)
	pill_style.content_margin_left = 8
	pill_style.content_margin_right = 12
	pill_style.content_margin_top = 3
	pill_style.content_margin_bottom = 3
	pill.add_theme_stylebox_override("panel", pill_style)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pill)
	var pill_row := HBoxContainer.new()
	pill_row.add_theme_constant_override("separation", 6)
	pill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(pill_row)
	pill_row.add_child(star(18.0))
	_count = UiKit.label("", 20, UiKit.INK)
	pill_row.add_child(_count)
	_dot = Panel.new()
	var dot_style := UiKit.box(UiKit.RED, 2, UiKit.INK, 0, 0)
	dot_style.set_corner_radius_all(int(DOT_SIZE))
	_dot.add_theme_stylebox_override("panel", dot_style)
	_dot.size = Vector2.ONE * DOT_SIZE
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dot)
	var bang := UiKit.label("!", 15, UiKit.PAPER)
	bang.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bang.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bang.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dot.add_child(bang)
	resized.connect(func() -> void: _dot.position = Vector2(size.x - DOT_SIZE * 0.6, -DOT_SIZE * 0.4))
	refresh()


func _ready() -> void:
	if OS.is_debug_build() and not _debug_opened and GameState.debug_args().has("rewards"):
		_debug_opened = true
		open.call_deferred()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		open()


## Shows the stars left and whether anything can be bought now.
func refresh() -> void:
	_count.text = str(Upgrades.balance(GameState.results, GameState.upgrades))
	_dot.visible = Upgrades.can_buy_any(GameState.results, GameState.upgrades)


func open() -> void:
	if is_instance_valid(_popup):
		return
	_popup = RewardsPopup.open(_host if _host != null else get_parent() as Control)
	_popup.changed.connect(refresh)
	_popup.closed.connect(refresh)
