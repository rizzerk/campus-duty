extends Control
## The Freedom Wall: after each day's report, 3 to 6 student posts about Window 3, picked by
## FreedomWall from what happened today. Bisaya first, English under it, and a reaction count.
## Regulars post under their own name and face. Enter, Space or the button goes on to the next
## day, or to the end-of-season evaluation after the last one. Before the last day a Rewards
## button sits next to it. Text lives in
## data/freedom_wall.json.

## The green band with the title and the way on, then the cork board the posts are pinned to.
const BAND := Rect2(0, 0, 1280, 104)
const BOARD := Rect2(36, 112, 1208, 596)
const NOTE_WIDTH := 548
const NOTE_GAP := Vector2(28, 12)
## The wooden frame's width, 5 art pixels (art/wall/frame.png is a 9-slice with this margin).
const FRAME := 15
const BOARD_SHADOW := 6

## Pixel art from tools/art/cute_art.py. The note is a white 9-slice tinted per post; its margins
## (left, top, right, bottom) take in the gummed strip at the top and the curled corner.
const BAND_TILE := preload("res://art/wall/band_tile.png")
const SCALLOP := preload("res://art/wall/scallop.png")
const CORK_TILE := preload("res://art/wall/cork_tile.png")
const FRAME_TEXTURE := preload("res://art/wall/frame.png")
const BUNTING := preload("res://art/wall/bunting.png")
const NOTE_TEXTURE := preload("res://art/wall/note.png")
const NOTE_SLICE := [6, 9, 18, 18]
const ANONYMOUS := preload("res://art/wall/anonymous.png")
const PINS := ["red", "blue", "yellow", "green", "pink"]
const TAPES := ["pink", "mint", "yellow"]
const STICKERS := ["heart", "star", "flower", "smiley", "cat"]
## Sticky-note colours, one per post in turn: cream, lemon, pink, mint, sky, lilac.
const NOTE_TINTS := [Color("#fffaf0"), Color("#fff1a8"), Color("#ffd9e4"), Color("#d4f0de"), Color("#d9e7ff"), Color("#e8ddff")]
## Seconds between one note fading in and the next. A fade, not motion, so reduced motion keeps it.
const STAGGER := 0.12
## Keys are ignored this long after the wall opens, so a double tap on the report can't skip it.
const KEY_GRACE_MS := 400

var _text: Dictionary = {}
var _leaving: bool = false
var _next: Button
var _opened_ms: int = 0


func _ready() -> void:
	# Opened on its own (say, with F6 in the editor) there's no day to post about.
	if GameState.last_summary.is_empty():
		GameState.go_to(GameState.day_start_scene())
		return
	Sfx.play_bgm("menu")
	_text = GameData.json("freedom_wall")["screen"]
	var day: int = GameState.day
	_opened_ms = Time.get_ticks_msec()
	var room := ColorRect.new()
	room.color = UiKit.GREEN
	room.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(room)
	_place(_band(day), BAND)
	_board(day)
	# The notes, centred across and down the board, so a quiet day looks pinned up on purpose.
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	var top_gap := Control.new()
	top_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(top_gap)
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", int(NOTE_GAP.x))
	flow.add_theme_constant_override("v_separation", int(NOTE_GAP.y))
	column.add_child(flow)
	var bottom_gap := Control.new()
	bottom_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(bottom_gap)
	var inside := BOARD.grow(-FRAME - 10)
	_place(column, inside)
	# The notes measure tall until their text knows its width, which stretches the column far
	# below the board. Each time they settle on a new height, fit the column back to the board.
	flow.minimum_size_changed.connect(func() -> void: column.size = inside.size)
	var regulars := _regulars_by_id()
	var posts := FreedomWall.posts(GameState.last_summary, GameState.last_history, day, FreedomWall.seed_for(GameState.base_seed, day))
	for i in posts.size():
		var note := _pinned(_card(posts[i], regulars, i), i)
		flow.add_child(note)
		note.modulate.a = 0.0
		note.create_tween().tween_property(note, "modulate:a", 1.0, 0.2).set_delay(0.15 + i * STAGGER)
	Sfx.play("paper_slide")
	if OS.is_debug_build():
		_report_layout.call_deferred(flow)


func _unhandled_key_input(event: InputEvent) -> void:
	# Ignore key repeats, so the Enter held from the report can't skip the wall.
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if Time.get_ticks_msec() - _opened_ms < KEY_GRACE_MS:
		return
	if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and _next != null:
		# Through the button, so a key press looks and sounds the same as a click.
		_next.pressed.emit()


## Only once, so a double click can't skip a day.
func _continue() -> void:
	if _leaving:
		return
	_leaving = true
	if GameState.is_last_day():
		GameState.go_to("evaluation")
	else:
		GameState.next_day()


## The cork board: a hard shadow, tiled cork, a string of bunting, the wooden frame and stickers
## on its corners. A scalloped trim hangs from the band over the board's top edge.
func _board(day: int) -> void:
	var shadow := ColorRect.new()
	shadow.color = UiKit.INK
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(shadow, Rect2(BOARD.position + Vector2.ONE * BOARD_SHADOW, BOARD.size))
	var cork := TextureRect.new()
	cork.texture = CORK_TILE
	cork.stretch_mode = TextureRect.STRETCH_TILE
	cork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(cork, BOARD.grow(-FRAME + 3))
	var face := BOARD.grow(-FRAME)
	var bunting := TextureRect.new()
	bunting.texture = BUNTING
	bunting.stretch_mode = TextureRect.STRETCH_TILE
	bunting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(bunting, Rect2(face.position.x, face.position.y - 3, face.size.x, BUNTING.get_height()))
	var frame := NinePatchRect.new()
	frame.texture = FRAME_TEXTURE
	frame.draw_center = false
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in 4:
		frame.set_patch_margin(side, FRAME)
	_place(frame, BOARD)
	var trim := TextureRect.new()
	trim.texture = SCALLOP
	trim.stretch_mode = TextureRect.STRETCH_TILE
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(trim, Rect2(0, BAND.end.y - 1, BAND.size.x, SCALLOP.get_height()))
	# Four of the five stickers, a different four each day, stuck over the frame's corners.
	var corners := [Vector2(BOARD.position.x - 14, BOARD.end.y - 46), Vector2(BOARD.end.x - 40, BOARD.end.y - 44),
		Vector2(BOARD.position.x - 12, BOARD.position.y + 26), Vector2(BOARD.end.x - 42, BOARD.position.y + 28)]
	var turns := [-10.0, 8.0, 6.0, -7.0]
	for i in corners.size():
		var sticker := _sticker(STICKERS[(day + i) % STICKERS.size()], turns[i])
		_place(sticker, Rect2(corners[i], sticker.texture.get_size()))


## The green band: the title and today's subtitle on the left, the way on at the right.
func _band(day: int) -> Control:
	var band := PanelContainer.new()
	var style := UiKit.slice(BAND_TILE, [0, 0, 0, 0], [60, 0, 36, 0], false)
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	band.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	band.add_child(row)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 0)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(head)
	var title := UiKit.label(_text["title"], 44, UiKit.GOLD)
	title.add_theme_color_override("font_shadow_color", UiKit.INK)
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 3)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 14)
	title_row.add_child(title)
	var heart := _sticker("heart", -8.0)
	heart.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(heart)
	head.add_child(title_row)
	head.add_child(UiKit.label(String(_text["subtitle"]).format({ "day": day }), 20, Color("#cfe0d6")))
	_next = UiKit.button(_text["evaluation"] if GameState.is_last_day() else _text["next_day"], UiKit.GOLD, UiKit.INK, 24)
	_next.custom_minimum_size = Vector2(320, 60)
	_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_next.pressed.connect(_continue)
	# Rewards next to the way on, while there's still a shift to spend them on.
	if not GameState.is_last_day():
		var rewards := RewardsButton.make(self, Vector2(250, 60))
		rewards.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(rewards)
	row.add_child(_next)
	return band


## A note stuck to the board: tilted a little one way or the other, held up by a pushpin or, on
## every third note, a strip of washi tape. Containers reset rotation, so the note sits in a plain
## holder that takes its size.
func _pinned(card: Control, index: int) -> Control:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size.x = NOTE_WIDTH
	holder.add_child(card)
	card.rotation_degrees = [-1.2, 0.9, 0.6, -0.8, 1.1, -0.5][index % 6]
	var taped := index % 3 == 1
	var holdfast := TextureRect.new()
	holdfast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if taped:
		holdfast.texture = load("res://art/wall/tape_%s.png" % TAPES[(index / 3) % TAPES.size()])
		holdfast.pivot_offset = holdfast.texture.get_size() / 2.0
		holdfast.rotation_degrees = -4.0 if index % 2 else 3.0
	else:
		holdfast.texture = load("res://art/wall/pin_%s.png" % PINS[index % PINS.size()])
	holder.add_child(holdfast)
	card.resized.connect(func() -> void:
		card.pivot_offset = card.size / 2.0
		holder.custom_minimum_size = card.size
		var across := card.size.x / 2.0 - holdfast.texture.get_width() / 2.0
		# The tape straddles the top edge; the pin's head sits just inside it.
		holdfast.position = Vector2(across, -10.0) if taped else Vector2(across + 4.0, -9.0))
	return holder


## One post: who posted it (a regular's face and name, or an anonymous tag), the Bisaya, the
## English under it, and how many reactions it got.
func _card(post: Dictionary, regulars: Dictionary, index: int) -> Control:
	var card := PanelContainer.new()
	var tint: Color = NOTE_TINTS[index % NOTE_TINTS.size()]
	card.add_theme_stylebox_override("panel", UiKit.slice(NOTE_TEXTURE, NOTE_SLICE, [14, 16, 16, 16], true, tint))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 4)
	card.add_child(lines)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	lines.add_child(head)
	var regular: Dictionary = regulars.get(post["author"], {})
	var name_text: String = _text["anonymous"]
	if regular.is_empty():
		var ghost := TextureRect.new()
		ghost.texture = ANONYMOUS
		ghost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(ghost)
	else:
		var parts := PortraitGen.roll(int(regular["portrait_seed"]), false, int(regular["year"]), String(regular["gender"]))
		parts["expression"] = "nervous" if String(post["when"]).ends_with("_bad") else "happy"
		head.add_child(UiKit.portrait_frame(parts, 32, UiKit.INK, Color("#9fd0e8"), 2))
		name_text = "#%d %s" % [int(regular["number"]), regular["name"]]
	var who := UiKit.label(name_text, 20, UiKit.INK)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(who)
	var likes := UiKit.label(String(_text["reactions"]).format({ "likes": post["likes"] }), 18, UiKit.MUTED)
	likes.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(likes)
	lines.add_child(UiKit.wrapped(post["ceb"], 20, UiKit.INK))
	lines.add_child(UiKit.wrapped(post["en"], 20, UiKit.MUTED))
	return card


## Debug builds only: once the notes have settled, says how many sit inside the board, so
## tests/smoke.sh fails if a layout change pushes them off it.
func _report_layout(flow: Control) -> void:
	for i in 3:
		await get_tree().process_frame
	var notes := flow.get_children()
	var inside := notes.filter(func(note: Control) -> bool: return BOARD.encloses(note.get_global_rect()))
	print("freedom_wall: %d/%d notes on the board" % [inside.size(), notes.size()])


func _place(node: Control, rect: Rect2) -> void:
	add_child(node)
	node.position = rect.position
	node.size = rect.size
	# Wrapped labels measure tall before they know their width; set the size again once laid out.
	(func() -> void: node.size = rect.size).call_deferred()


## events.json regulars by id, for the posts they write themselves.
static func _regulars_by_id() -> Dictionary:
	var by_id := {}
	for regular: Dictionary in GameData.json("events")["regulars"]:
		by_id[String(regular["id"])] = regular
	return by_id


## A die-cut sticker from art/wall/, turned a little.
func _sticker(sticker_name: String, degrees: float) -> TextureRect:
	var sticker := TextureRect.new()
	sticker.texture = load("res://art/wall/sticker_%s.png" % sticker_name)
	sticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sticker.pivot_offset = sticker.texture.get_size() / 2.0
	sticker.rotation_degrees = degrees
	return sticker
