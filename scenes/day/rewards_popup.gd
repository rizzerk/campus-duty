class_name RewardsPopup
extends Control
## The Rewards pop-up: desk upgrades bought with the season's stars, opened from the Rewards
## button (RewardsButton) on the screens before a shift. One card per upgrade with what it does
## and what it costs, and the desk below with everything bought so far. Buying saves straight
## away. 1 to 3 buy; Esc, R or a click outside closes it. Keys go no further while it's open, so
## Enter can't start the day behind it. Text in data/upgrades.json, rules in Upgrades.

signal changed
signal closed

## Above everything on the screen behind it, sparkles and stickers included.
const LAYER := 50
const SHEET := Rect2(70, 44, 1140, 632)
const BAND_HEIGHT := 92.0
const CARD_SIZE := Vector2(340, 330)
const CARD_GAP := 30
const CARDS_TOP := 114.0
const DESK_TOP := 470.0
## Where each upgrade stands on the desk, by its place in the list (x of its centre).
const DESK_SPOTS := [570.0, 900.0, 240.0]
## How far below the desk's top edge the upgrades' feet rest.
const DESK_FEET := 120.0
## Each card's picture sits on its own pastel, in list order.
const BACKDROPS := [Color("#fff1b8"), Color("#ffd9e2"), Color("#d9ecff")]
const BAND_TILE := preload("res://art/wall/band_tile.png")
const SCALLOP := preload("res://art/wall/scallop.png")
const WALL_TILE := preload("res://art/calendar/wall_tile.png")
const CARD_TEXTURE := preload("res://art/calendar/cell.png")
const CARD_SLICE := [6, 6, 9, 9]
const OWNED_TINT := Color("#e3f4ea")
const WOOD_INK := Color("#6b4a2b")

var _text: Dictionary = {}
var _box: Control
var _cards: HBoxContainer
var _balance: Label
var _desk_items: Control
var _empty_desk: Label
var _buttons: Dictionary = {}
var _closing: bool = false


static func open(parent: Control) -> RewardsPopup:
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	parent.add_child(layer)
	var popup := RewardsPopup.new()
	layer.add_child(popup)
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup._build()
	Sfx.play("paper_slide")
	Juice.slide_in(popup._box, Vector2(0, 40), 0.3)
	return popup


func _build() -> void:
	_text = GameData.json("upgrades")["screen"]
	var dim := ColorRect.new()
	dim.color = Color(0.11, 0.16, 0.13, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(dim)
	_box = Control.new()
	_box.position = SHEET.position
	_box.size = SHEET.size
	add_child(_box)
	var shadow := ColorRect.new()
	shadow.color = UiKit.INK
	shadow.position = Vector2(7, 7)
	shadow.size = SHEET.size
	_box.add_child(shadow)
	var sheet := Control.new()
	sheet.clip_contents = true
	sheet.size = SHEET.size
	# Clicks on the sheet stay on the sheet; only the dim around it closes the pop-up.
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.add_child(sheet)
	var wall := TextureRect.new()
	wall.texture = WALL_TILE
	wall.stretch_mode = TextureRect.STRETCH_TILE
	wall.size = SHEET.size
	sheet.add_child(wall)
	var desk := UiKit.desk()
	_put(sheet, desk, Rect2(0, DESK_TOP, SHEET.size.x, SHEET.size.y - DESK_TOP))
	_put(sheet, _band(), Rect2(0, 0, SHEET.size.x, BAND_HEIGHT))
	var trim := TextureRect.new()
	trim.texture = SCALLOP
	trim.stretch_mode = TextureRect.STRETCH_TILE
	_put(sheet, trim, Rect2(0, BAND_HEIGHT - 1, SHEET.size.x, SCALLOP.get_height()))
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", CARD_GAP)
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_put(sheet, _cards, Rect2(0, CARDS_TOP, SHEET.size.x, CARD_SIZE.y))
	_put(sheet, UiKit.label(String(_text["desk"]).to_upper(), 16, WOOD_INK), Rect2(24, DESK_TOP + 18, 300, 24))
	_empty_desk = UiKit.label(_text["empty_desk"], 20, WOOD_INK)
	_empty_desk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_put(sheet, _empty_desk, Rect2(0, DESK_TOP + 66, SHEET.size.x, 30))
	_desk_items = Control.new()
	_desk_items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(sheet, _desk_items, Rect2(Vector2.ZERO, SHEET.size))
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), 4))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size = SHEET.size
	_box.add_child(frame)
	_refresh()


## Keys stop here while the pop-up is open: the screen behind never sees them.
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo:
		return
	if event.keycode in [KEY_ESCAPE, KEY_R]:
		close()
		return
	var index: int = [KEY_1, KEY_2, KEY_3].find(event.keycode)
	if index >= 0 and index < Upgrades.all().size():
		var button: Button = _buttons.get(Upgrades.all()[index]["id"])
		if button != null and not button.disabled:
			button.pressed.emit()


func close() -> void:
	if _closing:
		return
	_closing = true
	closed.emit()
	# The layer it sits on goes with it.
	get_parent().queue_free()


func _buy(id: String) -> void:
	if not GameState.buy_upgrade(id):
		Sfx.play("wrong")
		return
	Sfx.play("stamp")
	Sfx.play("pop", 0.03, 1.2)
	_refresh(id)
	changed.emit()


## Rebuilds the cards, the balance and the desk. just_bought pops onto the desk.
func _refresh(just_bought: String = "") -> void:
	_balance.text = String(_text["balance"]).format({ "stars": Upgrades.balance(GameState.results, GameState.upgrades) })
	UiKit.clear(_cards)
	_buttons.clear()
	var list := Upgrades.all()
	for i in list.size():
		_cards.add_child(_card(list[i], i))
	UiKit.clear(_desk_items)
	for i in list.size():
		if GameState.upgrades.has(list[i]["id"]):
			var item := _desk_item(list[i], i)
			if list[i]["id"] == just_bought:
				Juice.punch(item, 1.2, 0.25)
	_empty_desk.visible = GameState.upgrades.is_empty()


## The green band: title and subtitle on the left, the stars to spend and Close at the right.
func _band() -> Control:
	var band := PanelContainer.new()
	var style := UiKit.slice(BAND_TILE, [0, 0, 0, 0], [36, 0, 24, 0], false)
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	band.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	band.add_child(row)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 0)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(head)
	var title := UiKit.label(_text["title"], 40, UiKit.GOLD)
	title.add_theme_color_override("font_shadow_color", UiKit.INK)
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 3)
	head.add_child(title)
	head.add_child(UiKit.label(_text["subtitle"], 18, Color("#cfe0d6")))
	var wallet := PanelContainer.new()
	var tag := UiKit.box(UiKit.CREAM, 3, UiKit.INK, 3, 0)
	tag.set_corner_radius_all(8)
	tag.content_margin_left = 12
	tag.content_margin_right = 16
	tag.content_margin_top = 6
	tag.content_margin_bottom = 6
	wallet.add_theme_stylebox_override("panel", tag)
	wallet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(wallet)
	var wallet_row := HBoxContainer.new()
	wallet_row.add_theme_constant_override("separation", 8)
	wallet.add_child(wallet_row)
	wallet_row.add_child(RewardsButton.star(28.0))
	_balance = UiKit.label("", 24, UiKit.INK)
	_balance.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wallet_row.add_child(_balance)
	var close_button := UiKit.button(_text["close"], UiKit.PAPER, UiKit.INK, 20)
	close_button.custom_minimum_size = Vector2(170, 54)
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(close)
	row.add_child(close_button)
	return band


## One upgrade: its picture, name, what it does, and its price with a Buy button, or a note that
## it's already on the desk.
func _card(upgrade: Dictionary, index: int) -> Control:
	var id: String = upgrade["id"]
	var owned := GameState.upgrades.has(id)
	var card := PanelContainer.new()
	card.custom_minimum_size = CARD_SIZE
	card.add_theme_stylebox_override("panel", UiKit.slice(CARD_TEXTURE, CARD_SLICE, [16, 16, 16, 16], true, OWNED_TINT if owned else Color.WHITE))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	card.add_child(body)
	var backdrop := PanelContainer.new()
	var back_style := UiKit.box(BACKDROPS[index % BACKDROPS.size()], 2, UiKit.INK, 0, 0)
	back_style.set_corner_radius_all(10)
	backdrop.add_theme_stylebox_override("panel", back_style)
	backdrop.custom_minimum_size.y = 120
	body.add_child(backdrop)
	var picture := TextureRect.new()
	picture.texture = RewardsButton.art(upgrade)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	backdrop.add_child(picture)
	body.add_child(UiKit.label(upgrade["name"], 24))
	var about := UiKit.wrapped(upgrade["text"], 17, Color("#3a463e"))
	about.custom_minimum_size.x = CARD_SIZE.x - 32
	body.add_child(about)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(spacer)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	body.add_child(foot)
	if owned:
		foot.add_child(CheckMark.new(true, 28))
		var note := UiKit.label(_text["owned"], 22, UiKit.OK)
		note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foot.add_child(note)
		return card
	var cost := Upgrades.cost(id)
	foot.add_child(RewardsButton.star(28.0))
	var price := UiKit.label(str(cost), 26)
	price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(price)
	var missing := cost - Upgrades.balance(GameState.results, GameState.upgrades)
	var label: String = "%d  %s" % [index + 1, _text["buy"]] if missing <= 0 else String(_text["short"]).format({ "missing": missing })
	var buy := UiKit.button(label, UiKit.GREEN, UiKit.PAPER, 20)
	buy.custom_minimum_size = Vector2(170, 48)
	buy.disabled = missing > 0
	buy.pressed.connect(_buy.bind(id))
	foot.add_child(buy)
	_buttons[id] = buy
	return card


## The upgrade standing on the desk, its feet near the desk's top.
func _desk_item(upgrade: Dictionary, index: int) -> Control:
	var item := TextureRect.new()
	item.texture = RewardsButton.art(upgrade)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art_size := item.texture.get_size()
	var x: float = DESK_SPOTS[index % DESK_SPOTS.size()]
	item.position = Vector2(x - art_size.x / 2.0, DESK_TOP + DESK_FEET - art_size.y)
	item.size = art_size
	item.pivot_offset = Vector2(art_size.x / 2.0, art_size.y)
	_desk_items.add_child(item)
	return item


func _put(parent: Control, node: Control, rect: Rect2) -> void:
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	# Wrapped labels measure tall before they know their width; set the size again once laid out.
	(func() -> void: node.size = rect.size).call_deferred()
