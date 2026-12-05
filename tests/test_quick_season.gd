extends SceneTree
## Run: godot --headless --path . --script res://tests/test_quick_season.gd
##
## The Quick Season (data/quick_season.json): the demo plays the same scripted students every time,
## every one of them can be solved with what the player has that day, every problem, action, tool
## and regular shows up, nothing is saved, and the full season is left exactly as it was.

const TEST_DIR := "user://test_quick_saves"
## Minutes after arriving that a student reaches the window, roughly, for the office check.
const REACH_MINUTES := 5.0

var _failures: int = 0


func _init() -> void:
	# Autoloads (GameState, Achievements) are only in the tree after the first frame.
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	_test_full_season_untouched()
	GameData.use_season(GameData.QUICK_SEASON)
	_test_shape()
	_test_exact_students()
	_test_shift_lines()
	_test_solvable()
	_test_department_only_for_adjusting()
	_test_coverage()
	_test_rulebook_and_wall()
	_test_no_saves_no_achievements()
	_test_memo_back_asks_twice()
	GameData.use_season(GameData.FULL_SEASON)
	_test_switching_back()
	print("quick_season: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)


func _quick_seed() -> int:
	return int(GameData.days()["seed"])


func _mixed_days() -> Array:
	var days: Dictionary = GameData.days()
	return range(int(days["first_day"]), int(days["last_day"]) + 1).filter(func(day: int) -> bool: return ScriptedLine.has_line(day))


## Students and their arrival order, as a fingerprint: same inputs, same shift.
func _fingerprint(day: int, seed_value: int) -> Array:
	var shift := ShiftState.new(day, seed_value)
	var found: Array = []
	for arrival: Dictionary in shift._arrivals + shift.line.map(func(student: Dictionary) -> Dictionary: return { "student": student }):
		var student: Dictionary = arrival["student"]
		found.append("%s|%s|%s" % [student["name"], ",".join(student["problems"]), student["visit"]])
	found.sort()
	return found


## The full season reads days.json as before, whatever the Quick Season holds.
func _test_full_season_untouched() -> void:
	_check(not GameData.is_quick(), "the game starts on the full season")
	_check(GameData.days() == GameData.json("days"), "the full season is days.json")
	_check(int(GameData.days()["last_day"]) == 10, "the full season has 10 days")
	_check(String(GameData.day(2)["phase"]) == "4th-year enrollment", "day 2 is the full season's")


func _test_shape() -> void:
	var days: Dictionary = GameData.days()
	# The tutorial is the full season's day 1 with fewer students: the same rules and buttons.
	var full_one: Dictionary = GameData.json(GameData.FULL_SEASON)["days"]["1"]
	for key: String in ["onboarding", "rules", "actions", "reject_reasons", "visits", "years", "problems", "max_problems", "patience_mistake_penalty"]:
		_check(full_one.has(key) and GameData.day(1).get(key) == full_one.get(key), "the tutorial's %s match the full season's day 1" % key)
	_check(GameData.is_quick(), "the switch turns the Quick Season on")
	_check(int(days["first_day"]) == 1 and int(days["last_day"]) == 4, "the Quick Season has 4 days")
	_check(_quick_seed() > 0, "the Quick Season has its own fixed seed")
	_check(ShiftEvents.is_onboarding(1), "day 1 is the tutorial")
	_check(_mixed_days() == [2, 3, 4], "days 2 to 4 are written out")
	var visits := {}
	for day: int in _mixed_days():
		var info := GameData.day(day)
		var line: Array = info["line"]
		var rush := 0
		for wave: Dictionary in info.get("rush", []):
			rush += int(wave["count"])
		_check(line.size() <= ScriptedLine.MAX_ENTRIES, "day %d's line fits its seed blocks" % day)
		_check(int(info["students"]) + rush == line.size(), "day %d: students plus rush match the written line" % day)
		_check(int(info["start_line"]) <= int(info["students"]), "day %d starts with at most its students in line" % day)
		_check(not ShiftEvents.bulletin_for_day(day).is_empty(), "day %d has its own bulletin" % day)
		_check(info.has("events"), "day %d lists its own events (never the full season's)" % day)
		var last_at := -1.0
		for event: Dictionary in ShiftEvents.events_for_day(day):
			_check(float(event["at"]) < 60.0, "day %d's event %s fires early enough to be seen" % [day, event["id"]])
			# The shift takes events from the front of the list, so a later one would hold the rest back.
			_check(float(event["at"]) >= last_at, "day %d's event %s is listed in time order" % [day, event["id"]])
			last_at = float(event["at"])
		var regulars: Array = []
		for entry: Dictionary in line:
			for id: String in entry.get("problems", []):
				_check(GameData.json("problems").has(id), "day %d: %s is a known problem" % [day, id])
			if entry.has("regular"):
				_check(not ScriptedLine.regular_info(entry["regular"]).is_empty(), "day %d: %s is a known regular" % [day, entry["regular"]])
				_check(entry.has("ceb") and entry.has("en"), "day %d: %s has a line in both languages" % [day, entry["regular"]])
				_check(not regulars.has(entry["regular"]), "day %d: %s comes at most once" % [day, entry["regular"]])
				regulars.append(entry["regular"])
				visits[entry["regular"]] = int(visits.get(entry["regular"], 0)) + 1
			if entry.has("trait"):
				_check(GameData.json("traits").has(entry["trait"]), "day %d: trait %s exists" % [day, entry["trait"]])
			if entry.has("favor"):
				_check(GameData.json("favors").has(entry["favor"]), "day %d: favor %s exists" % [day, entry["favor"]])
	# Each regular's story needs a beginning and an end: at least two visits.
	for regular: Dictionary in GameData.json("events")["regulars"]:
		_check(int(visits.get(regular["id"], 0)) >= 2, "%s visits at least twice" % regular["id"])


## Each written entry gets a student with exactly what it asks for.
func _test_exact_students() -> void:
	for day: int in _mixed_days():
		var entries: Array = GameData.day(day)["line"]
		var students := ScriptedLine.students(day, _quick_seed())
		_check(students.size() == entries.size(), "day %d: one student per entry" % day)
		for i in entries.size():
			var entry: Dictionary = entries[i]
			var student: Dictionary = students[i]
			var wanted: Array = entry.get("problems", []).duplicate()
			wanted.sort()
			var has: Array = student["problems"].duplicate()
			has.sort()
			var what := "day %d student %d" % [day, i + 1]
			_check(has == wanted, "%s has exactly %s (got %s)" % [what, wanted, has])
			if entry.has("visit"):
				_check(student["visit"] == entry["visit"], "%s came for %s" % [what, entry["visit"]])
			if entry.has("course"):
				_check(entry["course"].has(student["request"].get("course", "")), "%s asks for one of %s" % [what, entry["course"]])
			if entry.has("regular"):
				var regular := ScriptedLine.regular_info(entry["regular"])
				_check(student.get("regular_id", "") == entry["regular"], "%s is %s" % [what, entry["regular"]])
				_check(student["program"] == regular["program"] and int(student["year"]) == int(regular["year"]), "%s keeps the regular's program and year" % what)
				_check(student["line"]["en"].find("{") == -1, "%s's line has its blanks filled" % what)
			else:
				_check(String(student["trait"]) == String(entry.get("trait", "")), "%s has only the trait the entry gives" % what)
				var favor := String(entry.get("favor", GameData.json("traits").get(entry.get("trait", ""), {}).get("favor", "")))
				_check(String(student["favor"]) == favor, "%s offers only the favor the entry gives" % what)
				_check(String(student["priority"]) == String(entry.get("priority", "")), "%s's priority is the entry's" % what)
			_check(bool(student["no_id"]) == bool(entry.get("no_id", false)), "%s brings their ID unless the entry says not" % what)
			_check(String(student.get("tip", "")) == String(entry.get("tip", "")), "%s carries the entry's tip" % what)
		var again := ScriptedLine.students(day, _quick_seed())
		_check(again.map(func(s: Dictionary) -> String: return s["name"]) == students.map(func(s: Dictionary) -> String: return s["name"]), "day %d: same seed, same students" % day)


## The shift brings the written line in order, regulars with their own numbers, no shared IDs.
func _test_shift_lines() -> void:
	var tutorial := ShiftState.new(1, _quick_seed())
	_check(tutorial.total_students == int(GameData.day(1)["students"]), "the tutorial has its students")
	_check(tutorial.line.size() + tutorial._arrivals.size() == tutorial.total_students, "every tutorial student is in line or coming")
	var steps: Array = tutorial.line.map(func(student: Dictionary) -> String: return String(student.get("onboarding_step", "")))
	_check(steps.slice(0, 4) == ["clean_approve", "flag_and_reject", "triage_and_windows", "triage_target"], "the tutorial walks through every onboarding step")
	for day: int in _mixed_days():
		var entries: Array = GameData.day(day)["line"]
		var shift := ShiftState.new(day, _quick_seed())
		var arrived: Array = shift.line.duplicate()
		for arrival: Dictionary in shift._arrivals:
			arrived.append(arrival["student"])
		_check(arrived.size() == entries.size() and shift.total_students == entries.size(), "day %d brings the whole written line" % day)
		var ids := {}
		for i in mini(arrived.size(), entries.size()):
			var student: Dictionary = arrived[i]
			_check(String(student.get("regular_id", "")) == String(entries[i].get("regular", "")), "day %d slot %d is who the line says" % [day, i + 1])
			if entries[i].has("regular"):
				_check(int(student["number"]) == int(ScriptedLine.regular_info(entries[i]["regular"])["number"]), "day %d: the regular keeps their number" % day)
			ids[student["record"]["id_number"]] = true
		_check(ids.size() == arrived.size(), "day %d: no two students share an ID number" % day)
		var rushed := 0
		for arrival: Dictionary in shift._arrivals:
			if arrival["rush"]:
				rushed += 1
		var rush_count := 0
		for wave: Dictionary in GameData.day(day).get("rush", []):
			rush_count += int(wave["count"])
		_check(rushed == rush_count, "day %d's rush wave brings %d" % [day, rush_count])


## The right call for every written student is something the player has that day: the action is
## unlocked, a turn-away reason is on the menu, and an office it needs is open (or Hold works).
func _test_solvable() -> void:
	var state: Node = root.get_node("GameState")
	for day: int in _mixed_days():
		state.day = day
		var actions: Array = state.unlocked_actions()
		var reasons: Array = state.unlocked_reject_reasons()
		var shift := ShiftState.new(day, _quick_seed())
		var arrivals: Array = shift.line.map(func(student: Dictionary) -> Dictionary: return { "student": student, "at": 0.0 }) + shift._arrivals
		for arrival: Dictionary in arrivals:
			var student: Dictionary = arrival["student"]
			var offices := OfficeSchedule.snapshot(day, float(arrival["at"]) + REACH_MINUTES)
			var call := RulesCheck.expected(student, offices)
			var action := String(call["action"])
			var what := "day %d %s" % [day, student["name"]]
			# No office opens or closes just as they come in, so the tip and the answer agree.
			var on_arrival := RulesCheck.expected(student, OfficeSchedule.snapshot(day, float(arrival["at"])))
			_check(on_arrival["action"] == action, "%s: the right call is the same on arrival and a few minutes later" % what)
			_check(actions.has("route" if action.begins_with("route:") else action), "%s: %s is unlocked" % [what, action])
			if action == "reject":
				_check(reasons.has(call["reason_id"]), "%s: the turn-away reason %s is on the menu" % [what, call["reason_id"]])
			_check(call["reason_id"] != "office_closed", "%s isn't sent home because an office is closed all day" % what)
	state.day = 1


## The department list only covers adjusting: an unlisted department paying tuition isn't turned
## away, one adding a subject is.
func _test_department_only_for_adjusting() -> void:
	var payer := StudentGen.make(7, 4, [], { "program": "BSIT", "year": 2, "visit": "tuition_payment", "problems": [] })
	_check(not StudentGen.outside_departments(payer) and not payer["problems"].has("wrong_department"), "a tuition payer from an unlisted department isn't turned away")
	var adder := StudentGen.make(7, 4, [], { "program": "BSIT", "year": 2, "visit": "add_subject", "problems": [] })
	_check(adder["problems"].has("wrong_department"), "an unlisted department adding a subject still is")


## Across the Quick Season: every problem type, every action and tool, every regular on every
## mixed day, a favor offer, a trait and a rush wave.
func _test_coverage() -> void:
	var problems := {}
	var calls := {}
	var favors := 0
	var traits := {}
	var no_id := 0
	for day: int in [1] + _mixed_days():
		for id: String in GameData.day_problems(day):
			problems[id] = true
		if not ScriptedLine.has_line(day):
			continue
		var shift := ShiftState.new(day, _quick_seed())
		var arrivals: Array = shift.line.map(func(student: Dictionary) -> Dictionary: return { "student": student, "at": 0.0 }) + shift._arrivals
		for arrival: Dictionary in arrivals:
			var student: Dictionary = arrival["student"]
			calls[RulesCheck.expected(student, OfficeSchedule.snapshot(day, float(arrival["at"]) + REACH_MINUTES))["action"]] = true
			if String(student["favor"]) != "":
				favors += 1
			if String(student["trait"]) != "":
				traits[student["trait"]] = true
			if student["no_id"]:
				no_id += 1
	for id: String in GameData.json("problems"):
		_check(problems.has(id), "the Quick Season shows %s" % id)
	for action: String in ["approve", "fix", "reject", "hold", "route:cashier", "route:consultation", "route:dean"]:
		_check(calls.has(action), "some student's right call is %s" % action)
	# The section picker, reset tool and change tool each open for their own problem.
	for tool_problem: String in ["closed_section", "ismis_login", "overpayment"]:
		_check(problems.has(tool_problem), "the tool for %s gets used" % tool_problem)
	_check(favors >= 1, "someone offers a favor")
	_check(traits.size() >= 2, "at least two traits show up")
	_check(no_id >= 1, "someone comes without an ID")
	var rush := false
	for day: int in _mixed_days():
		rush = rush or not GameData.day(day).get("rush", []).is_empty()
	_check(rush, "a rush wave comes")
	_check(SpotCheck.applies(2) and not SpotCheck.applies(1), "the spot check starts on the first mixed day")


func _test_rulebook_and_wall() -> void:
	var all_topics: int = GameData.json("rulebook")["topics"].size()
	_check(Rulebook.unlocked_topics(2).size() == all_topics, "a mixed day opens every rulebook topic")
	_check(Rulebook.unlocked_topics(1).size() < all_topics, "the tutorial opens only the basics")
	var titles := {}
	for topic: Dictionary in GameData.json("rulebook")["topics"]:
		for entry: Dictionary in topic["entries"]:
			titles[entry["title"]] = true
	for day: int in _mixed_days():
		for title: String in GameData.day(day).get("rulebook_new", []):
			_check(titles.has(title), "day %d's new rule '%s' is in the rulebook" % [day, title])
	_check(Rulebook.is_new({ "day": 3, "title": "Full section" }, 2), "day 2 marks the full section rule new")
	_check(not Rulebook.is_new({ "day": 6, "title": "Open market" }, 3), "day 3 doesn't mark open market new (it never happens here)")
	_check(Rulebook.is_new({ "day": 1, "title": "Flagging" }, 1), "the tutorial marks its own rules new")
	# Each problem is taught the day it first comes: its first student carries a tip, and a rulebook
	# entry about it is marked new that day.
	var taught := {}
	for day: int in _mixed_days():
		var news: Array = GameData.day(day).get("rulebook_new", [])
		for entry: Dictionary in GameData.day(day)["line"]:
			for id: String in entry.get("problems", []):
				if taught.has(id):
					continue
				taught[id] = true
				_check(String(entry.get("tip", "")) != "", "day %d: the first %s student has a tip" % [day, id])
				var in_book := false
				for topic: Dictionary in GameData.json("rulebook")["topics"]:
					for book_entry: Dictionary in topic["entries"]:
						in_book = in_book or (book_entry.get("problems", []).has(id) and news.has(book_entry["title"]))
				_check(in_book, "day %d marks a rulebook entry about %s new" % [day, id])
	_check(FreedomWall.wall_days(3) == [7, 8], "a quick day's wall takes posts from its full-season days")
	# Day 3 is adjustment: the open market's own posts would be about something else.
	_check(not FreedomWall.conditions({ "stars": 3 }, [], 3).any(func(keys: Array) -> bool: return keys.has("day_6")), "day 3's wall never posts about open market")
	var posts := FreedomWall.posts({ "stars": 3 }, [], 4, 1)
	_check(posts.size() >= 3, "the wall still pins enough posts")
	for post: Dictionary in posts:
		_check(not String(post["when"]).begins_with("day_") or String(post["when"]) in ["day_9", "day_10"], "only posts about extension or payment day show on day 4")


## A Quick Season is set up unsaved, writes no save slot and unlocks nothing, even right after a
## saved season was played; and a saved season still reads whole while the Quick Season is on.
func _test_no_saves_no_achievements() -> void:
	var state: Node = root.get_node("GameState")
	var directory := SaveSlots.directory
	SaveSlots.directory = TEST_DIR
	GameData.use_season(GameData.FULL_SEASON)
	# As if a saved season in slot 1 was just played, then Quick Season was picked from the title.
	state.slot = 1
	state.prepare_quick_season()
	_check(GameData.is_quick() and state.slot == 0, "the Quick Season plays unsaved")
	_check(state.day == 1 and state.base_seed == _quick_seed(), "it starts on day 1 with its own seed")
	_check(state.day_start_scene() == "memo", "its days open on the memo, not the calendar")
	state.save_game()
	for slot in range(1, SaveSlots.SLOTS + 1):
		_check(not FileAccess.file_exists(SaveSlots.path(slot)), "slot %d stays empty" % slot)
		_check(not FileAccess.file_exists(SaveSlots.path(slot) + ".tmp"), "slot %d gets no temp file either" % slot)
	_check(not root.get_node("Achievements").counts_now(), "achievements don't count in the Quick Season")
	# A day-8 save read while the Quick Season (4 days) is on keeps its day and every result.
	var results := {}
	for number in range(1, 8):
		results[number] = { "stars": 2, "weighted_accuracy": 0.8 }
	var save := SaveSlots.unpack(JSON.parse_string(JSON.stringify(SaveSlots.pack(8, 5, results, 1))))
	_check(not save.is_empty() and int(save["day"]) == 8 and save["results"].size() == 7, "a full-season save reads whole during a Quick Season")
	SaveSlots.directory = directory


## The run isn't saved, so one Back on the memo (a stray Android Back gesture) only arms the button;
## it takes a second press to leave for the title.
func _test_memo_back_asks_twice() -> void:
	var memo: Control = load("res://scenes/day/memo.tscn").instantiate()
	root.add_child(memo)
	memo._back()
	_check(not memo._started and memo._back_armed, "one Back on a Quick Season memo doesn't leave the run")
	_check(memo._back_button.text == "Leave run?", "the Back button asks before leaving")
	root.remove_child(memo)
	memo.free()


## Back on the full season, everything is as it was before the Quick Season was touched.
func _test_switching_back() -> void:
	_check(not GameData.is_quick() and int(GameData.days()["last_day"]) == 10, "the switch goes back to the full season")
	_check(root.get_node("Achievements").counts_now(), "achievements count again")
	_check(root.get_node("GameState").day_start_scene() == "calendar", "full-season days open on the calendar")
	_check(Rulebook.through(2) == 2 and FreedomWall.wall_days(6) == [6], "the rulebook and wall use the day itself")
	_check(not ScriptedLine.has_line(6), "full-season days aren't scripted")
	_check(Evaluation.first_day_of("closed_section") == 3, "first days come from the full season again")
	var before := _fingerprint(6, 42)
	GameData.use_season(GameData.QUICK_SEASON)
	_check(Evaluation.first_day_of("closed_section") == 2, "and from the Quick Season while it plays")
	ShiftState.new(2, _quick_seed())
	GameData.use_season(GameData.FULL_SEASON)
	_check(_fingerprint(6, 42) == before, "a Quick Season in between doesn't change a full-season day")
	GameData.use_season(GameData.QUICK_SEASON)
	var made_up := DebugSeason.make({ "regulars": "good" })
	GameData.use_season(GameData.FULL_SEASON)
	_check(made_up.size() == 4 and made_up[2]["regulars"].has("jericho_112") and not made_up[1]["regulars"].has("jericho_112"), "a debug Quick Season's regulars come on the days the line has them")
