extends Control
## Step 1 of each day: the season calendar on the office wall. Past days are crossed off with the
## stars they earned, today is circled, and days that aren't built yet are greyed out. The text
## lives in data/season.json and the rules for each square in Season. From here the player goes
## on to the morning memo; the Rewards button above it spends stars on desk upgrades.

const COLUMNS := 5
const CALENDAR := Rect2(48, 48, 800, 536)
const RING_COUNT := 6
## Fixed so the wrapped phase names know their width up front. Two weeks fill the calendar.
const CELL_SIZE := Vector2(146, 186)
const CROSS_COLOR := Color(0.722, 0.22, 0.165, 0.85)

## Pixel art from tools/art/cute_art.py. A day card is a white 9-slice (margins left, top, right,
## bottom) tinted per day, so it stands out on the grid paper.
const WALL_TILE := preload("res://art/calendar/wall_tile.png")
const PAGE_TILE := preload("res://art/calendar/page_tile.png")
const CELL_TEXTURE := preload("res://art/calendar/cell.png")
const CELL_SLICE := [6, 6, 9, 9]
const RING := preload("res://art/calendar/ring.png")
const SPARKLE := preload("res://art/calendar/sparkle.png")
## Monday to Friday: pink, lemon, mint, sky, lilac. Each day's header and weekday tab take its colour.
const WEEKDAY_COLORS := [Color("#ffd6e0"), Color("#ffe9a8"), Color("#c9ecd6"), Color("#cfe3ff"), Color("#e3d4ff")]
const LOCKED_TINT := Color("#e4e8e5")
const LOCKED_HEAD := Color("#d3d9d5")

var _started: bool = false
var _today_cell: Control


func _ready() -> void:
	Sfx.play_bgm("menu")
	var wall := TextureRect.new()
	wall.texture = WALL_TILE
	wall.stretch_mode = TextureRect.STRETCH_TILE
	wall.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(wall)
	_place(UiKit.desk(), Rect2(0, 612, 1280, 108))
	_place(_calendar(), CALENDAR)
	_add_rings()
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 18)
	_place(side, Rect2(880, 48, 352, 636))
	side.add_child(_today_card())
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(spacer)
	side.add_child(RewardsButton.make(self))
	var start := UiKit.button("Read today's memo", UiKit.GREEN, UiKit.PAPER, 26)
	start.custom_minimum_size.y = 60
	start.pressed.connect(_start)
	side.add_child(start)
	var back := UiKit.button("Esc  Back to title", UiKit.PAPER, UiKit.INK, 22)
	back.custom_minimum_size.y = 52 if UiKit.touch_mode() else 46
	back.pressed.connect(_back)
	side.add_child(back)
	if _today_cell != null:
		_add_sparkles.call_deferred()


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_start()
	elif event.keycode == KEY_ESCAPE:
		Sfx.play("click")
		_back()


## Only once, so a double click or a held key can't skip the memo.
func _start() -> void:
	if not _started:
		_started = true
		Sfx.play("paper_slide")
		GameState.go_to("memo")


func _back() -> void:
	if not _started:
		_started = true
		GameState.go_to("title")


func _calendar() -> Control:
	var season: Dictionary = GameData.json("season")
	var card := UiKit.card(UiKit.CREAM, 0, 6, 4)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 0)
	card.add_child(layout)
	var band := PanelContainer.new()
	band.add_theme_stylebox_override("panel", UiKit.box(UiKit.GREEN, 0, UiKit.INK, 0, 0))
	band.custom_minimum_size.y = 76
	layout.add_child(band)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	band.add_child(head)
	head.add_child(UiKit.label(season["month"].to_upper(), 44, UiKit.GOLD))
	head.add_child(UiKit.label(season["title"], 24, UiKit.PAPER))
	var trim := ColorRect.new()
	trim.color = UiKit.GOLD
	trim.custom_minimum_size.y = 6
	layout.add_child(trim)
	# The page: warm grid paper, so the white day cards stand out.
	var page := PanelContainer.new()
	var paper := UiKit.slice(PAGE_TILE, [0, 0, 0, 0], [14, 10, 14, 14], false)
	paper.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	paper.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	page.add_theme_stylebox_override("panel", paper)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(page)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	page.add_child(grid)
	for i in season["weekdays"].size():
		grid.add_child(_weekday(season["weekdays"][i], WEEKDAY_COLORS[i % WEEKDAY_COLORS.size()]))
	var days: Array = season["days"]
	for i in days.size():
		grid.add_child(_cell(days[i], Season.state(int(days[i]["day"]), GameState.day, GameState.results), WEEKDAY_COLORS[i % COLUMNS]))
	return card


## A weekday's name on a tab in that day's colour.
func _weekday(weekday: String, color: Color) -> Control:
	var tab := PanelContainer.new()
	var style := UiKit.box(color, 2, UiKit.INK, 0, 1)
	style.set_corner_radius_all(8)
	tab.add_theme_stylebox_override("panel", style)
	tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_label := UiKit.label(weekday, 16, UiKit.INK)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tab.add_child(name_label)
	return tab


## One day: a card with a coloured header (the date and the day number), the
## phase under it, then today's tag, the stars earned, Lorna's note or "Coming soon".
func _cell(item: Dictionary, look: String, color: Color) -> Control:
	var number := int(item["day"])
	var locked := look == "locked"
	var cell := PanelContainer.new()
	cell.custom_minimum_size = CELL_SIZE
	var tint: Color = { "today": UiKit.GOLD_PALE, "locked": LOCKED_TINT, "failed": UiKit.RED_PALE }.get(look, Color.WHITE)
	cell.add_theme_stylebox_override("panel", UiKit.slice(CELL_TEXTURE, CELL_SLICE, [6, 6, 6, 6], true, tint))
	if not locked:
		cell.tooltip_text = item["teaser"]
	if look == "today":
		_today_cell = cell
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(body)
	var header := PanelContainer.new()
	var head_color: Color = UiKit.GOLD if look == "today" else LOCKED_HEAD if locked else color
	var head_style := UiKit.box(head_color, 2, UiKit.SOFT if locked else UiKit.INK, 0, 0)
	head_style.set_corner_radius_all(5)
	head_style.content_margin_left = 6
	head_style.content_margin_right = 6
	head_style.content_margin_bottom = 2
	header.add_theme_stylebox_override("panel", head_style)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(header)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(top)
	var date := UiKit.label(str(int(item["date"])), 36, UiKit.SOFT if locked else UiKit.INK)
	date.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(date)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(gap)
	var day_tag := UiKit.label("DAY %d" % number, 14, UiKit.SOFT if locked else UiKit.MUTED)
	day_tag.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(day_tag)
	var phase := UiKit.wrapped(item["phase"], 17, UiKit.MUTED if locked else UiKit.INK)
	# The cell's width minus its padding.
	phase.custom_minimum_size.x = CELL_SIZE.x - 12
	body.add_child(phase)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(spacer)
	match look:
		"today":
			body.add_child(_tag("TODAY", UiKit.RED, Color.WHITE))
			_circle(date)
		"past":
			var stars := StarRow.new()
			stars.star_size = 22.0
			stars.gap = 4.0
			stars.filled = int(GameState.results.get(number, {}).get("stars", 0))
			stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
			body.add_child(stars)
			_cross_off(date)
		"failed":
			body.add_child(_tag("LORNA TOOK OVER", UiKit.RED_PALE, UiKit.RED))
			_cross_off(date)
		"locked":
			body.add_child(UiKit.label("Coming soon", 15, UiKit.MUTED))
	return cell


## Little twinkles round today's square, once the grid has laid it out. They fade in and out
## (a fade, not motion, so reduced motion keeps them, just still).
func _add_sparkles() -> void:
	await get_tree().process_frame
	var rect := _today_cell.get_global_rect()
	var spots := [rect.position + Vector2(-10, -10), rect.position + Vector2(rect.size.x - 12, -10), rect.position + Vector2(rect.size.x - 14, rect.size.y - 22)]
	for i in spots.size():
		var sparkle := TextureRect.new()
		sparkle.texture = SPARKLE
		sparkle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(sparkle, Rect2(spots[i], SPARKLE.get_size()))
		if not Settings.reduced_motion:
			var twinkle := sparkle.create_tween().set_loops()
			twinkle.tween_interval(i * 0.35)
			twinkle.tween_property(sparkle, "modulate:a", 0.25, 0.6)
			twinkle.tween_property(sparkle, "modulate:a", 1.0, 0.6)


## Today's date gets a red marker circle, drawn over the number.
func _circle(date: Label) -> void:
	date.draw.connect(func() -> void:
		var text_width := date.get_theme_font("font").get_string_size(date.text, HORIZONTAL_ALIGNMENT_LEFT, -1, date.get_theme_font_size("font_size")).x
		var center := Vector2(text_width / 2.0, date.size.y / 2.0)
		date.draw_arc(center, maxf(text_width, date.size.y) * 0.5, 0.0, TAU, 40, UiKit.RED, 3.0))


## Days already worked get a marker slash through the date.
func _cross_off(date: Label) -> void:
	date.draw.connect(func() -> void:
		var text_width := date.get_theme_font("font").get_string_size(date.text, HORIZONTAL_ALIGNMENT_LEFT, -1, date.get_theme_font_size("font_size")).x
		date.draw_line(Vector2(-4, date.size.y * 0.78), Vector2(text_width + 4, date.size.y * 0.22), CROSS_COLOR, 4.0))


func _tag(text: String, bg: Color, fg: Color) -> Control:
	var tag := UiKit.label(text, 15, fg)
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tag.add_theme_stylebox_override("normal", UiKit.box(bg, 2, UiKit.INK, 0, 3))
	return tag


## Binder rings along the top edge, so the calendar hangs on the wall.
func _add_rings() -> void:
	var spacing := CALENDAR.size.x / (RING_COUNT + 1)
	for i in RING_COUNT:
		var ring := TextureRect.new()
		ring.texture = RING
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(ring, Rect2(CALENDAR.position.x + spacing * (i + 1) - RING.get_width() / 2.0, CALENDAR.position.y - 20, RING.get_width(), RING.get_height()))


func _today_card() -> Control:
	var today := Season.entry(GameState.day)
	var card := UiKit.card(UiKit.CREAM, 18, 5)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	card.add_child(list)
	list.add_child(UiKit.label("TODAY", 17, UiKit.MUTED))
	list.add_child(UiKit.wrapped("Day %d · %s" % [GameState.day, today.get("phase", GameData.day(GameState.day)["phase"])], 30))
	if today.has("teaser"):
		list.add_child(UiKit.wrapped(today["teaser"], 20, Color("#3a463e")))
	var line := ColorRect.new()
	line.color = UiKit.SOFT
	line.custom_minimum_size.y = 3
	list.add_child(line)
	list.add_child(UiKit.label("SEASON SO FAR", 17, UiKit.MUTED))
	var played := GameState.results.size()
	if played == 0:
		list.add_child(UiKit.wrapped("First day at Window 3. Ma'am Lorna's memo is waiting on the desk.", 20, Color("#3a463e")))
	else:
		list.add_child(UiKit.label("%d of %d stars" % [GameState.season_stars(), played * GameData.json("balance")["star_thresholds"].size()], 26))
		list.add_child(UiKit.label("%d day%s worked" % [played, "" if played == 1 else "s"], 18, Color("#3a463e")))
	return card


func _place(node: Control, rect: Rect2) -> void:
	add_child(node)
	node.position = rect.position
	node.size = rect.size
