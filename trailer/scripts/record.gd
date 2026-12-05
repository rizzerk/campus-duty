extends SceneTree
## Plays Campus Duty by itself for the trailer: a scripted player with a visible cursor scans IDs,
## flags mismatches, stamps and hands papers back while Godot's Movie Maker records the window.
## Run it through scripts/record.sh, which records every take in scripts/takes.txt.
##
## After `--`, the game's own debug jump arguments (--day, --seed, --scene, --quick, --accuracy...)
## plus these:
##   --seconds=N    stop after N seconds of footage (default 40)
##   --students=N   stop once N students have been served
##   --pace=F       think time: 1 is relaxed, 0.6 brisk
##   --minute=M     move the shift clock to M minutes after 8:00 before playing
##   --favor        do the favor whenever a student asks for one
##   --wrong=N      make the Nth decision wrong on purpose (1-based)
##   --target=P     play briskly until a student with problem P is at the window
##   --press=K@S    press key K at S seconds (comma separated), for screens that aren't a shift
##   --open=PATH    open this scene instead of a debug jump (the title screen, say)
##   --end          once --students are served, run the clock out so the day ends
##   --after=wall   once the shift ends, stay on the day report, then the Freedom Wall
##   --report=S     seconds on the day report (default 5), --wall=S on the Freedom Wall (default 8)
##   --fps=N        the Movie Maker frame rate record.sh uses (default 60), for the log
##   --log=PATH     where the event log (what happened on which frame) is written
## Music is muted so the footage carries only the game's sound effects. Achievements start empty
## and aren't saved, so every take unlocks (and shows) the same ones and the player's own progress
## is never touched; record.sh also points user:// at a folder of its own.

const INK := Color("#1d2a22")
const GOLD := Color("#e0b23a")

var _args: Dictionary = {}
var _fps: float = 60.0
var _frame: int = 0
var _limit: int = 0
var _started: bool = false
var _finished: bool = false
var _events: Array = []
var _pointer: Pointer
var _decisions: int = 0


## The cursor: a big arrow (it has to read in a trailer) and a gold ring on every click.
class Pointer extends Control:
	var press: float = 0.0
	var ring: float = -1.0

	func _draw() -> void:
		if ring >= 0.0:
			draw_arc(Vector2.ZERO, 6.0 + ring * 28.0, 0.0, TAU, 40, Color(GOLD, 1.0 - ring), 4.0)
		var s := 1.4 * (1.0 - 0.18 * press)
		var points := PackedVector2Array([
			Vector2(0, 0), Vector2(0, 21), Vector2(5, 16.5), Vector2(9, 25),
			Vector2(13, 23.5), Vector2(9, 15), Vector2(16, 15), Vector2(0, 0),
		])
		var shadow := PackedVector2Array()
		for i in points.size():
			points[i] *= s
			shadow.append(points[i] + Vector2(2.5, 3.0))
		draw_colored_polygon(shadow, Color(INK, 0.35))
		draw_colored_polygon(points, Color.WHITE)
		draw_polyline(points, INK, 2.5, true)


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--"):
			var pair := arg.trim_prefix("--").split("=", true, 1)
			_args[pair[0]] = pair[1] if pair.size() > 1 else "true"
	_fps = float(_args.get("fps", "60"))
	_limit = int(float(_args.get("seconds", "40")) * _fps)
	Sfx.bgm_volume_db = -80.0
	root.get_node("Achievements").save_path = ""


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 1:
		if _args.has("open"):
			change_scene_to_file(String(_args["open"]))
		else:
			root.get_node("GameState").debug_jump()
	if Sfx._bgm_player != null and is_instance_valid(Sfx._bgm_player):
		Sfx._bgm_player.volume_db = -80.0
	if not _started and _frame > 2 and current_scene != null:
		_started = true
		_add_pointer()
		_run()
	if _frame >= _limit:
		_finished = true
	if _finished:
		_write_log()
	return _finished


func _run() -> void:
	_schedule_presses()
	var scene := current_scene
	if "shift" in scene and scene.get("shift") != null:
		await _play_shift(scene)
		if _args.get("after", "") == "wall":
			await _report_and_wall()
		else:
			# Hold on the last moment for a second so a clip can end cleanly.
			await _wait(1.0)
		_finished = true


## After the shift: the day report at normal speed, then Enter to the Freedom Wall.
func _report_and_wall() -> void:
	_pointer.visible = false
	await _until(func() -> bool: return _on_scene("day_report"), 12.0)
	_log("report")
	await _wait(float(_args.get("report", "5")))
	_key(KEY_ENTER)
	await _until(func() -> bool: return _on_scene("freedom_wall"), 6.0)
	_log("wall")
	await _wait(float(_args.get("wall", "8")))


func _on_scene(name: String) -> bool:
	return current_scene != null and current_scene.scene_file_path.ends_with("/%s.tscn" % name)


func _until(done: Callable, seconds: float) -> void:
	var left := seconds
	while not done.call() and left > 0.0:
		await process_frame
		left -= 1.0 / _fps


## --press=SPACE@2.5,ENTER@6: keys for screens that aren't a shift (memo, report, wall).
func _schedule_presses() -> void:
	for item: String in String(_args.get("press", "")).split(",", false):
		var parts := item.split("@")
		var code := OS.find_keycode_from_string(parts[0])
		var at := float(parts[1]) if parts.size() > 1 else 1.0
		(func() -> void:
			await _wait(at)
			_log("press", {"key": parts[0]})
			_key(code)).call()


func _play_shift(w: Node) -> void:
	await _wait(0.6)
	if _args.has("minute"):
		w.shift.minute = float(_args["minute"])
	var limit := int(_args.get("students", "999"))
	var served := 0
	var tries := 0
	var last: Dictionary = {}
	while not w.shift.ended and served < limit and not _finished:
		if w.shift.current.is_empty() or w._react_left > 0.0 or w._handing or w._menu != null:
			if w.shift.current.is_empty() and w._react_left <= 0.0 and w._call_next_button.visible:
				await _press(w._call_next_button, 0.6)
			await _wait(0.1)
			continue
		var student: Dictionary = w.shift.current
		tries = tries + 1 if student == last else 0
		last = student
		if tries > 2:
			# Something didn't take (a menu closed early?): stop rather than loop forever.
			_log("stuck", {"name": student["record"]["name"]})
			return
		await _serve(w, student)
		served += 1
		# Wait out the reaction before the next student is called.
		await _wait(0.4)
	if _args.has("end") and not w.shift.ended:
		# Movie Maker ignores Engine.time_scale, so the clock is moved to closing time instead.
		w.shift.minute = GameData.balance("shift_minutes")
		await _until(func() -> bool: return w.shift.ended, 2.0)
	_log("done", {"served": served, "ended": w.shift.ended})


func _serve(w: Node, s: Dictionary) -> void:
	var target := String(_args.get("target", ""))
	var reached: bool = target == "" or s["problems"].has(target) or _events.any(func(e: Dictionary) -> bool: return e["event"] == "target")
	if target != "" and s["problems"].has(target) and not _events.any(func(e: Dictionary) -> bool: return e["event"] == "target"):
		_log("target", {"problem": target})
	var p := float(_args.get("pace", "1")) * (1.0 if reached else 0.6)
	_log("student", {"name": s["record"]["name"], "problems": s["problems"].duplicate(), "visit": s.get("visit", "")})
	await _wait(0.8 * p)
	await _scan(w, s, p)
	if s["problems"].any(func(id: String) -> bool: return id in ["failed_prereq", "inc_prereq"]):
		await _press(w._ismis._tab_buttons["Grades"], p)
		_log("grades")
		await _wait(1.2 * p)
	await _flag_all(w, s, p)
	var want: Dictionary = RulesCheck.expected(s, w.shift.offices())
	var action: String = want["action"]
	_decisions += 1
	if _args.has("favor") and String(s.get("favor", "")) != "":
		action = "favor"
	elif int(_args.get("wrong", "0")) == _decisions:
		action = "reject" if want["action"] == "approve" else "approve"
	_log("decide", {"action": action, "want": want["action"]})
	await _decide(w, s, action, want, p)
	if w._pending.is_empty():
		_log("no_stamp", {"action": action})
		return
	_log("stamp", {"action": action})
	await _wait(0.6 * p)
	await _press(w._hand_back_button, p)
	_log("hand_back")
	await _wait(0.5)
	if not w.shift.history.is_empty():
		var entry: Dictionary = w.shift.history[-1]
		_log("verdict", {"correct": entry["correct"], "bent": entry["bent"], "action": entry["action"]})


func _scan(w: Node, s: Dictionary, p: float) -> void:
	if w._ismis.is_scanned():
		return
	var card := _id_card(w)
	var reader := _first_of(w._ismis, "IdReader")
	if card != null and reader != null:
		await _move_to(card, p)
		_tap()
		await _wait(0.12 * p)
		await _move_to(reader, p * 1.2)
		_key(KEY_S)
	else:
		# No ID card: type their number into the ISMIS search.
		var box: LineEdit = w._ismis._search
		await _move_to(box, p)
		_tap()
		var number := str(s["record"]["id_number"])
		for i in number.length():
			box.text = number.left(i + 1)
			await _wait(0.05)
		await _wait(0.2)
		w._ismis.search(number)
	_log("scan")
	await _wait(1.1 * p)


func _flag_all(w: Node, s: Dictionary, p: float) -> void:
	for diff: Array in Mismatch.real_differences(s):
		var key: String = diff[1]
		var row: Control = w._student_panel._rows.get("%d:%s" % [diff[0], key])
		if row == null:
			continue
		await _move_to(row, p)
		_tap()
		row.clicked.emit()
		await _wait(0.35 * p)
		var context := ""
		if key == "signature":
			context = str(s["papers"][diff[0]]["fields"].get("adviser", ""))
			await _press(w._ismis._tab_buttons["Advisers"], p)
			await _wait(0.4 * p)
		elif w._ismis._tab != "Record":
			await _press(w._ismis._tab_buttons["Record"], p)
			await _wait(0.3 * p)
		var record_row: Control = w._ismis._rows.get("%s:%s" % [key, context])
		if record_row == null:
			continue
		await _move_to(record_row, p)
		_tap()
		record_row.clicked.emit()
		_log("flag", {"key": key})
		await _wait(0.6 * p)


func _decide(w: Node, s: Dictionary, action: String, want: Dictionary, p: float) -> void:
	if action == "favor":
		await _press(w._favor_button, p)
		return
	var base := action.get_slice(":", 0)
	await _press(w._buttons[base], p)
	await _wait(0.45 * p)
	match base:
		"route":
			var offices: Array = GameData.json("offices").keys()
			await _press_option(w, offices.find(action.trim_prefix("route:")), p)
		"reject":
			var reason: String = want["reason_id"] if want["action"] == "reject" else _reasons()[0]
			await _press_option(w, _reasons().find(reason), p)
			if reason == "missing_requirement":
				await _wait(0.4 * p)
				var keys: Array = GameData.json("students")["grad_requirements"].map(func(r: Dictionary) -> String: return r["key"])
				for item: String in want["items"]:
					await _press_option(w, keys.find(item), p)
					await _wait(0.2 * p)
				await _press(_button_starting(w._menu, "Enter"), p)
		"fix":
			if w._menu is SectionPicker:
				await _pick_section(w._menu, s, p)
			elif w._menu is ResetTool:
				await _reset_password(w._menu, s, p)
			elif w._menu is ChangeTool:
				await _give_change(w._menu, s, p)


func _pick_section(picker: SectionPicker, s: Dictionary, p: float) -> void:
	await _wait(0.6 * p)
	var fitting := Timetable.fitting_sections(s)
	var index := -1
	for i in picker._sections.size():
		if not fitting.is_empty() and picker._sections[i]["code"] == fitting[0]:
			index = i
	if index == -1:
		return
	await _move_to(picker._cards[index], p)
	_tap()
	picker._select(index)
	_log("section", {"code": fitting[0]})
	await _wait(0.9 * p)
	await _press(picker._enroll, p)
	picker._confirm()


func _reset_password(tool: ResetTool, s: Dictionary, p: float) -> void:
	await _wait(0.4 * p)
	await _move_to(tool._number, p)
	_tap()
	var number := str(s["record"]["id_number"])
	for i in number.length():
		tool._number.text = number.left(i + 1)
		await _wait(0.045)
	tool._look_up(number)
	await _wait(0.6 * p)
	for i in tool._checks.size():
		await _move_to(tool._checks[i], p * 0.7)
		_tap()
		tool._toggle(i)
		await _wait(0.2 * p)
	await _press(tool._print, p)
	tool._print_slip()


func _give_change(tool: ChangeTool, s: Dictionary, p: float) -> void:
	await _wait(0.4 * p)
	await _move_to(tool._amount, p)
	_tap()
	var change := str(RulesCheck.change_due(s))
	for i in change.length():
		tool._amount.text = change.left(i + 1)
		tool._keep_digits(tool._amount.text)
		await _wait(0.08)
	await _wait(0.4 * p)
	await _press(tool._give, p)
	tool._hand_over()


## The Nth option of the open menu (numbered "1   ...", "2   ...").
func _press_option(w: Node, index: int, p: float) -> void:
	if index < 0 or w._menu == null:
		return
	var button := _button_starting(w._menu, "%d   " % (index + 1))
	if button != null:
		await _press(button, p)


func _button_starting(parent: Node, prefix: String) -> Button:
	if parent == null:
		return null
	for node: Node in parent.find_children("*", "Button", true, false):
		if (node as Button).text.begins_with(prefix):
			return node
	return null


## Moves the cursor onto a button, shows it pressed for a blink and presses it.
func _press(button: Button, p: float) -> void:
	if button == null or not is_instance_valid(button):
		return
	await _move_to(button, p)
	_tap()
	var normal := button.get_theme_stylebox("normal")
	button.add_theme_stylebox_override("normal", button.get_theme_stylebox("pressed"))
	await _wait(0.08)
	if is_instance_valid(button):
		button.add_theme_stylebox_override("normal", normal)
		if not button.disabled:
			button.pressed.emit()


func _move_to(target: Control, p: float) -> void:
	if target == null or not is_instance_valid(target) or _pointer == null:
		return
	var rect := target.get_global_rect()
	var to := rect.get_center() if rect.size.x < 260.0 else Vector2(rect.position.x + minf(rect.size.x * 0.4, 160.0), rect.get_center().y)
	# Paced like a person: longer trips take longer, then a short settle before the click.
	var distance := _pointer.position.distance_to(to)
	var seconds := clampf((0.2 + distance / 1300.0) * clampf(p, 0.6, 1.8), 0.16, 0.9)
	var tween := _pointer.create_tween()
	tween.tween_property(_pointer, "position", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	await _wait(0.1 * p)


func _tap() -> void:
	var tween := _pointer.create_tween()
	tween.tween_method(func(v: float) -> void:
		_pointer.press = sin(v * PI)
		_pointer.ring = v
		_pointer.queue_redraw(), 0.0, 1.0, 0.3)
	tween.tween_callback(func() -> void:
		_pointer.ring = -1.0
		_pointer.queue_redraw())


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)


func _id_card(w: Node) -> Control:
	for node: Node in w._student_panel.find_children("*", "PaperCard", true, false):
		if node.form_kind == "id_card":
			return node
	return null


func _first_of(parent: Node, type_name: String) -> Control:
	var found := parent.find_children("*", type_name, true, false)
	return found[0] if not found.is_empty() else null


func _add_pointer() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 128
	root.add_child(layer)
	_pointer = Pointer.new()
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.position = Vector2(700, 640)
	layer.add_child(_pointer)
	_pointer.visible = "shift" in current_scene and current_scene.get("shift") != null


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _log(event: String, data: Dictionary = {}) -> void:
	var entry := {"frame": _frame, "t": snappedf(_frame / _fps, 0.01), "event": event}
	entry.merge(data)
	_events.append(entry)


func _write_log() -> void:
	var path := String(_args.get("log", ""))
	if path == "":
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"fps": _fps, "args": _args, "events": _events}, "\t"))


## Reject reasons learned by today (the autoload isn't a name a --script can use directly).
func _reasons() -> Array:
	return root.get_node("GameState").unlocked_reject_reasons()
