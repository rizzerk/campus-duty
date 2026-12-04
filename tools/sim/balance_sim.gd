extends SceneTree
## Plays whole shifts headless with bot players and reports how hard each day is.
##
## Run from the repo root:
##   godot --headless --path . --script res://tools/sim/balance_sim.gd -- [options]
##
## Options:
##   --days=1-8                 days to play (a range or a single day; default: the whole season)
##   --seeds=20                 shifts per day and bot
##   --seed-base=1              first seed, so a second run can use fresh seeds
##   --bots=careful,average     which bots play (see BOTS)
##   --call-next                bots press Call next whenever the window is idle (skip the wait)
##   --set=key=value            override a balance.json key, or dayN.key[.sub] in days.json.
##                              Repeat for several. Nothing is written to disk. A day's own
##                              value wins over balance.json: day 1 sets its own
##                              patience_mistake_penalty, so change it with day1.patience_mistake_penalty.
##   --upgrades=none            desk upgrades the bots own: none (default), all (from day 1),
##                              earned (bought between days as each season's stars allow,
##                              cheapest first), or a list of ids like folding_chair,desk_fan
##   --quick                    play the Quick Season (data/quick_season.json) instead of the full
##                              season; --days and --set then name its days
##   --json                     print machine-readable results instead of a table
##   --bench                    time the generator and one shift per day, then stop

## One simulation step, in real seconds, like the shift tests.
const STEP := 0.25
## Seconds the window itself spends per decision, whoever plays: calling the next student,
## handing papers back and showing the verdict (CALL_DELAY + HAND_BACK + REACT in window.gd).
const WINDOW_OVERHEAD := 2.4

## How each bot plays. Times are real seconds, like a person at the keyboard.
##   overhead   the window's own dead time per decision (WINDOW_OVERHEAD; 0 for the ideal bot)
##   think      reading the papers and the record before deciding
##   per_paper  extra time per paper on the desk
##   tool       extra time when the section picker or the reset tool is needed
##   jitter     random spread on that time (0.3 = ±30%)
##   error      chance of a wrong call on a problem the player already knows
##   new_error  chance of a wrong call on the problem introduced today
##   clean_error  chance of wrongly turning away a student who had nothing wrong
##   flag       chance to flag each real mismatch it notices
##   favor      chance to accept a favor when a student offers one
##   priority   calls graduating and PWD students out of turn
const BOTS := {
	"perfect": { "overhead": 0.0, "think": 0.0, "per_paper": 0.0, "tool": 0.0, "jitter": 0.0, "error": 0.0, "new_error": 0.0, "clean_error": 0.0, "flag": 0.0, "favor": 0.0, "priority": true },
	"careful": { "overhead": WINDOW_OVERHEAD, "think": 6.0, "per_paper": 2.5, "tool": 8.0, "jitter": 0.25, "error": 0.0, "new_error": 0.0, "clean_error": 0.0, "flag": 0.8, "favor": 0.0, "priority": true },
	"average": { "overhead": WINDOW_OVERHEAD, "think": 7.0, "per_paper": 3.0, "tool": 10.0, "jitter": 0.4, "error": 0.07, "new_error": 0.18, "clean_error": 0.04, "flag": 0.5, "favor": 0.15, "priority": false },
	"sloppy": { "overhead": WINDOW_OVERHEAD, "think": 3.0, "per_paper": 1.0, "tool": 5.0, "jitter": 0.3, "error": 0.3, "new_error": 0.45, "clean_error": 0.15, "flag": 0.2, "favor": 0.6, "priority": false },
}
const ROUTES := ["route:cashier", "route:consultation", "route:dean"]
## With the barcode scanner the reset tool takes this share of its usual time when the student
## has an ID card: the number is scanned in, only the two facts are left to check.
const SCANNER_TOOL_SCALE := 0.6

var _failures: Array[String] = []
## --call-next: bots skip the wait whenever the window is idle, like a player pressing Call next.
var _call_next: bool = false
## --upgrades: "none", "all", "earned", or a list of upgrade ids.
var _upgrades: Variant = "none"


func _init() -> void:
	var options := _parse(OS.get_cmdline_user_args())
	_call_next = options["call_next"]
	_upgrades = options["upgrades"]
	if not _failures.is_empty():
		for message in _failures:
			printerr(message)
		quit(2)
		return
	_apply_overrides(options["set"])
	if not _failures.is_empty():
		for message in _failures:
			printerr(message)
		quit(2)
		return
	if options["bench"]:
		_bench(options["days"])
		quit(0)
		return
	var results: Array = []
	var mistakes: Dictionary = {}
	# bot -> seed -> { day: summary }: each seed played across the days is one season.
	var seasons: Dictionary = {}
	for day: int in options["days"]:
		for bot: String in options["bots"]:
			var runs: Array = []
			for n in int(options["seeds"]):
				var by_seed: Dictionary = seasons.get(bot, {})
				var season: Dictionary = by_seed.get(n, {})
				var run := _play_shift(day, int(options["seed_base"]) + n, bot, _owned(season))
				runs.append(run)
				season[day] = run
				by_seed[n] = season
				seasons[bot] = by_seed
			results.append(_aggregate(day, bot, runs))
			for run: Dictionary in runs:
				var by_bot: Dictionary = mistakes.get(bot, {})
				for problem: String in run["mistakes_by_problem"]:
					by_bot[problem] = int(by_bot.get(problem, 0)) + int(run["mistakes_by_problem"][problem])
				mistakes[bot] = by_bot
	if options["json"]:
		print(JSON.stringify({
			"days": options["days"],
			"bots": options["bots"],
			"seeds": options["seeds"],
			"seed_base": options["seed_base"],
			"set": options["set"],
			"upgrades": options["upgrades"],
			"results": results,
			"mistakes_by_problem": mistakes,
			"endings": _endings(seasons),
			"regulars": _regular_outcomes(seasons),
		}, "\t"))
	else:
		_print_table(results, mistakes, options)
		_print_endings(_endings(seasons), options)
		_print_regulars(_regular_outcomes(seasons))
	quit(0)


## Plays one shift and scores it the way GameState.finish_shift does.
func _play_shift(day: int, seed_value: int, bot_name: String, owned: Array = []) -> Dictionary:
	var bot: Dictionary = BOTS[bot_name]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([bot_name, day, seed_value])
	var shift := ShiftState.new(day, seed_value, owned)
	var scanner := Upgrades.reset_autofill(owned)
	var choices := _unlocked_actions(day)
	var decision_key := ""
	var waited := 0.0
	var think := 0.0
	var decision := {}
	var mistakes_by_problem := {}
	# Enough steps for the whole shift plus slack; a shift still running after this is flagged.
	var max_steps := int(GameData.balance("shift_seconds") / STEP * 1.5) + 100
	# Real seconds the shift took (a skipped wait, like pressing Call next, takes none).
	var played := 0.0
	for i in max_steps:
		if shift.ended:
			break
		shift.tick(STEP)
		played += STEP
		if shift.ended:
			break
		if shift.current.is_empty():
			if bot["priority"]:
				_call_priority(shift)
			shift.call_next()
		if shift.current.is_empty():
			if _call_next and shift.can_skip():
				shift.skip_wait()
			continue
		var student: Dictionary = shift.current
		var key := "%d:%d" % [int(student["number"]), shift.history.size()]
		if key != decision_key:
			decision_key = key
			waited = 0.0
			think = float(bot["overhead"]) + _think_time(bot, student, rng, scanner)
			decision = {}
		waited += STEP
		var want := RulesCheck.expected(student, shift.offices())
		# The picker is only open for the tool part of the thinking, so open market seats drain then.
		var picking: bool = want["problem"] == "closed_section" and waited < think and waited > think - float(bot["tool"])
		shift.choosing_section = picking
		if waited < think:
			continue
		shift.choosing_section = false
		# Decide once per student; while waiting for a bench seat, only the seat is re-checked.
		if decision.is_empty():
			decision = _decide(bot, student, want, choices, rng, day)
		if decision["action"] == "hold" and shift.bench_full():
			continue
		if decision["action"] == "fix" and want["problem"] == "closed_section":
			var fitting := Timetable.fitting_sections(student)
			decision["details"]["section"] = fitting[0] if not fitting.is_empty() else ""
		if decision["action"] == "fix" and want["problem"] == "overpayment":
			decision["details"]["change"] = RulesCheck.change_due(student)
		var result := shift.act(decision["action"], decision["details"])
		if result.is_empty() or result.has("error"):
			continue
		if not result.get("correct", true) and not result.get("bent", false):
			var problem: String = want["problem"] if want["problem"] != "" else PlaytestLog.CLEAN
			mistakes_by_problem[problem] = int(mistakes_by_problem.get(problem, 0)) + 1
		# A parent argues every routing, which costs the window minutes (window.gd _parent_argues).
		if String(decision["action"]).begins_with("route:") and student.get("trait", "") == "with_parent" and result.get("outcome", "") != "walked_out":
			shift.argue()
	var summary := Scoring.finish(shift.summary(), shift.history, seed_value, day)
	summary["patience_left"] = maxf(shift.patience, 0.0)
	summary["minute"] = shift.minute
	summary["seconds"] = played
	summary["mistakes_by_problem"] = mistakes_by_problem
	summary["unfinished"] = not shift.ended
	summary["upgrades"] = owned.size()
	return summary


## The upgrades a bot owns going into a day, from --upgrades. season holds the days it has played
## so far (day -> summary); "earned" spends their stars on the cheapest upgrades first.
func _owned(season: Dictionary) -> Array:
	if _upgrades is Array:
		return _upgrades
	match _upgrades:
		"all":
			return Upgrades.all().map(func(upgrade: Dictionary) -> String: return upgrade["id"])
		"earned":
			var by_cost := Upgrades.all().duplicate()
			by_cost.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["cost"]) < int(b["cost"]))
			var owned: Array = []
			for upgrade: Dictionary in by_cost:
				owned = Upgrades.buy(upgrade["id"], season, owned)
			return owned
	return []


## What the bot does with the student at the window. The section for a fix is picked at the moment
## of acting, since open market seats can drain while the bot waits.
func _decide(bot: Dictionary, student: Dictionary, want: Dictionary, choices: Array, rng: RandomNumberGenerator, day: int) -> Dictionary:
	if String(student.get("favor", "")) != "" and rng.randf() < float(bot["favor"]):
		return { "action": "favor", "details": {} }
	var action: String = want["action"]
	var details := {
		"section": "",
		"flags": _flags(bot, student, rng),
		"reason": want.get("reason_id", ""),
		"items": want.get("items", []),
	}
	var clean: bool = want["problem"] == ""
	var new_today: bool = not clean and GameData.day_problems(day).has(want["problem"]) and Evaluation.first_day_of(want["problem"]) == day
	var error_chance: float = bot["clean_error"] if clean else (bot["new_error"] if new_today else bot["error"])
	if rng.randf() < error_chance:
		var wrong: Array = choices.filter(func(choice: String) -> bool: return choice != action)
		if not wrong.is_empty():
			action = wrong[rng.randi_range(0, wrong.size() - 1)]
			if action == "reject":
				var reasons := _unlocked_reject_reasons(day)
				details["reason"] = reasons[rng.randi_range(0, reasons.size() - 1)] if not reasons.is_empty() else ""
	return { "action": action, "details": details }


## Flags each real mismatch the bot notices. A signature flag compares against the adviser on the slip.
func _flags(bot: Dictionary, student: Dictionary, rng: RandomNumberGenerator) -> Array:
	var flags: Array = []
	for pair: Array in Mismatch.real_differences(student):
		if rng.randf() >= float(bot["flag"]):
			continue
		var form: Dictionary = student["papers"][pair[0]]
		var context := String(form["fields"].get("adviser", "")) if pair[1] == "signature" else ""
		flags.append({ "form": pair[0], "key": pair[1], "context": context })
	return flags


func _think_time(bot: Dictionary, student: Dictionary, rng: RandomNumberGenerator, scanner: bool = false) -> float:
	var seconds: float = bot["think"] + bot["per_paper"] * student["papers"].size()
	for problem: String in student["problems"]:
		if problem == "ismis_login" and scanner and ResetTool.scanned_number(student) != "":
			seconds += bot["tool"] * SCANNER_TOOL_SCALE
		elif problem in ["closed_section", "ismis_login", "overpayment"]:
			seconds += bot["tool"]
	var spread: float = bot["jitter"]
	return maxf(0.0, seconds * rng.randf_range(1.0 - spread, 1.0 + spread))


## Calls the first graduating or PWD student to the front, as a careful player would.
func _call_priority(shift: ShiftState) -> void:
	for index in shift.line.size():
		if String(shift.line[index].get("priority", "")) != "":
			if index > 0:
				shift.call_out_of_turn(index)
			return


## The concrete actions a player has on this day, as GameState.unlocked_actions builds them.
func _unlocked_actions(day: int) -> Array:
	var actions: Array = []
	for number in range(int(GameData.days()["first_day"]), day + 1):
		for action: String in GameData.day(number).get("actions", []):
			if action == "route":
				actions.append_array(ROUTES)
			elif not actions.has(action):
				actions.append(action)
	return actions


func _unlocked_reject_reasons(day: int) -> Array:
	var reasons: Array = []
	for number in range(int(GameData.days()["first_day"]), day + 1):
		reasons.append_array(GameData.day(number).get("reject_reasons", []))
	return reasons


## How many of each bot's seasons ended each way (Evaluation.ending over the days played).
func _endings(seasons: Dictionary) -> Dictionary:
	var counts := {}
	for bot: String in seasons:
		var by_ending := {}
		for id: String in GameData.json("endings")["order"]:
			by_ending[id] = 0
		for n: int in seasons[bot]:
			var id: String = Evaluation.ending(seasons[bot][n])["id"]
			by_ending[id] = int(by_ending[id]) + 1
		counts[bot] = by_ending
	return counts


func _print_endings(counts: Dictionary, options: Dictionary) -> void:
	print("")
	print("Season endings over days %s (one season per seed):" % [options["days"]])
	for bot: String in counts:
		var parts: Array = counts[bot].keys().map(func(id: String) -> String: return "%s %d" % [id, counts[bot][id]])
		print("  %-8s %s" % [bot, ", ".join(parts)])


## bot -> outcome -> how many regulars got it, over every season (see Evaluation.regulars).
func _regular_outcomes(seasons: Dictionary) -> Dictionary:
	var counts := {}
	for bot: String in seasons:
		var by_outcome := { "good": 0, "mixed": 0, "bad": 0, "missed": 0 }
		for n: int in seasons[bot]:
			for regular: Dictionary in Evaluation.regulars(seasons[bot][n]):
				by_outcome[regular["outcome"]] = int(by_outcome[regular["outcome"]]) + 1
		counts[bot] = by_outcome
	return counts


func _print_regulars(counts: Dictionary) -> void:
	print("")
	print("Regulars' outcomes (every regular, every season):")
	for bot: String in counts:
		var parts: Array = counts[bot].keys().map(func(id: String) -> String: return "%s %d" % [id, counts[bot][id]])
		print("  %-8s %s" % [bot, ", ".join(parts)])


func _aggregate(day: int, bot: String, runs: Array) -> Dictionary:
	var count := float(maxi(runs.size(), 1))
	var histogram := [0, 0, 0, 0]
	var totals := { "stars": 0.0, "accuracy": 0.0, "weighted_accuracy": 0.0, "integrity": 0.0, "served_ratio": 0.0, "patience_left": 0.0, "mistakes": 0.0, "bends": 0.0, "caught_bends": 0.0, "walked_out": 0.0, "minute": 0.0, "seconds": 0.0, "upgrades": 0.0 }
	var fails := 0
	var unfinished := 0
	for run: Dictionary in runs:
		if run.get("unfinished", false):
			unfinished += 1
		histogram[clampi(int(run["stars"]), 0, 3)] += 1
		if run["reason"] == "patience":
			fails += 1
		for key: String in totals:
			totals[key] += float(run[key])
	var row := { "day": day, "bot": bot, "runs": runs.size(), "fail_rate": fails / count, "stars_histogram": histogram, "unfinished": unfinished }
	for key: String in totals:
		row[key] = totals[key] / count
	return row


func _print_table(results: Array, mistakes: Dictionary, options: Dictionary) -> void:
	print("Balance sim: %d seeds from %d, days %s" % [options["seeds"], options["seed_base"], options["days"]])
	if not options["set"].is_empty():
		print("Overrides: %s" % ", ".join(options["set"]))
	if options["upgrades"] is Array or options["upgrades"] != "none":
		print("Desk upgrades: %s" % (", ".join(options["upgrades"]) if options["upgrades"] is Array else options["upgrades"]))
	print("")
	print("%-4s %-8s %6s %-13s %6s %6s %6s %6s %7s %6s %6s %6s %6s" % ["day", "bot", "stars", "0/1/2/3", "fail", "acc", "wacc", "integ", "served", "pat", "mist", "favor", "secs"])
	var seconds_by_bot := {}
	for row: Dictionary in results:
		var histogram: Array = row["stars_histogram"]
		print("%-4d %-8s %6.2f %-13s %5.0f%% %5.0f%% %5.0f%% %6.0f %6.0f%% %6.0f %6.1f %6.1f %6.0f" % [
			row["day"], row["bot"], row["stars"], "/".join(histogram.map(func(n: int) -> String: return str(n))),
			row["fail_rate"] * 100.0, row["accuracy"] * 100.0, row["weighted_accuracy"] * 100.0, row["integrity"], row["served_ratio"] * 100.0,
			row["patience_left"], row["mistakes"], row["bends"], row["seconds"],
		])
		seconds_by_bot[row["bot"]] = float(seconds_by_bot.get(row["bot"], 0.0)) + float(row["seconds"])
	# Shift time only: the screens between shifts come on top.
	print("Shift time over these days: %s" % ", ".join(seconds_by_bot.keys().map(func(bot: String) -> String:
		return "%s %.1f min" % [bot, float(seconds_by_bot[bot]) / 60.0])))
	var unfinished: Array = results.filter(func(row: Dictionary) -> bool: return row["unfinished"] > 0)
	for row: Dictionary in unfinished:
		print("WARNING: day %d %s: %d shifts hit the step cap before ending; their numbers are wrong" % [row["day"], row["bot"], row["unfinished"]])
	print("")
	print("Wrong calls by problem (all days, all seeds):")
	for bot: String in mistakes:
		var by_problem: Dictionary = mistakes[bot]
		var keys := by_problem.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return by_problem[a] > by_problem[b])
		var parts: Array = keys.map(func(key: String) -> String: return "%s %d" % [key, by_problem[key]])
		print("  %-8s %s" % [bot, ", ".join(parts) if not parts.is_empty() else "none"])


## Times the generator and one perfect shift per day, for spotting slowdowns. A scripted day (the
## Quick Season's) times building its written line instead of plain rolls.
func _bench(days: Array) -> void:
	var day_for_gen: int = days[days.size() - 1]
	var started := Time.get_ticks_usec()
	if ScriptedLine.has_line(day_for_gen):
		for seed_value in range(1, 101):
			ScriptedLine.students(day_for_gen, seed_value)
		print("bench: ScriptedLine.students x100 (day %d): %.1f ms" % [day_for_gen, (Time.get_ticks_usec() - started) / 1000.0])
	else:
		for seed_value in 1000:
			StudentGen.make(seed_value, day_for_gen)
		print("bench: StudentGen.make x1000 (day %d): %.1f ms" % [day_for_gen, (Time.get_ticks_usec() - started) / 1000.0])
	var total_ms := 0.0
	for day: int in days:
		started = Time.get_ticks_usec()
		_play_shift(day, 1, "perfect")
		var shift_ms := (Time.get_ticks_usec() - started) / 1000.0
		total_ms += shift_ms
		print("bench: day %d shift (perfect bot): %.1f ms" % [day, shift_ms])
	print("bench: all shifts: %.1f ms" % total_ms)


func _parse(args: PackedStringArray) -> Dictionary:
	# First, so the day range and --set below are the Quick Season's.
	GameData.use_season(GameData.QUICK_SEASON if args.has("--quick") else GameData.FULL_SEASON)
	var days_data: Dictionary = GameData.days()
	var options := {
		"days": range(int(days_data["first_day"]), int(days_data["last_day"]) + 1),
		"seeds": 20,
		"seed_base": 1,
		"bots": ["careful", "average", "sloppy"],
		"set": [],
		"json": false,
		"bench": false,
		"call_next": false,
		"upgrades": "none",
	}
	for arg: String in args:
		var pair := arg.trim_prefix("--").split("=", true, 1)
		var key := pair[0]
		var value := pair[1] if pair.size() > 1 else ""
		match key:
			"days":
				var bounds := value.split("-")
				if not bounds[0].is_valid_int() or (bounds.size() > 1 and not bounds[1].is_valid_int()):
					_failures.append("--days takes a day or a range, like 6 or 1-8")
					continue
				var low := bounds[0].to_int()
				var high := bounds[1].to_int() if bounds.size() > 1 else low
				options["days"] = range(maxi(low, int(days_data["first_day"])), mini(high, int(days_data["last_day"])) + 1)
			"seeds":
				options["seeds"] = clampi(value.to_int(), 1, 1000)
			"seed-base":
				options["seed_base"] = maxi(1, value.to_int())
			"bots":
				var bots: Array = []
				for name in value.split(","):
					if BOTS.has(name):
						bots.append(name)
					else:
						_failures.append("unknown bot '%s' (have %s)" % [name, ", ".join(BOTS.keys())])
				options["bots"] = bots
			"set":
				options["set"].append(value)
			"json":
				options["json"] = true
			"bench":
				options["bench"] = true
			"call-next":
				options["call_next"] = true
			"upgrades":
				if value in ["none", "all", "earned"]:
					options["upgrades"] = value
					continue
				var ids: Array = []
				for id in value.split(",", false):
					if Upgrades.exists(id):
						ids.append(id)
					else:
						_failures.append("unknown upgrade '%s' (have %s)" % [id, ", ".join(Upgrades.all().map(func(u: Dictionary) -> String: return u["id"]))])
				options["upgrades"] = ids
			"quick":
				pass
			_:
				_failures.append("unknown option --%s" % key)
	return options


## Applies --set overrides to the cached data. balance keys: name=value. Day keys: day6.students=24
## or day6.problems.closed_section=0.5.
func _apply_overrides(sets: Array) -> void:
	for item: String in sets:
		var pair := item.split("=", true, 1)
		if pair.size() < 2:
			_failures.append("--set needs key=value, got '%s'" % item)
			continue
		var value: Variant = JSON.parse_string(pair[1])
		if value == null:
			value = pair[1]
		var path := pair[0].split(".")
		var target: Dictionary
		if path[0].begins_with("day") and path[0].trim_prefix("day").is_valid_int():
			var days: Dictionary = GameData.days()["days"]
			var number := path[0].trim_prefix("day")
			if not days.has(number):
				_failures.append("--set: there is no day %s" % number)
				continue
			target = days[number]
			path = path.slice(1)
			if path.is_empty():
				_failures.append("--set: name a key inside day %s, like day%s.students=20" % [number, number])
				continue
		else:
			target = GameData.json("balance")
			if path.size() == 1 and not target.has(path[0]):
				_failures.append("--set: balance.json has no key '%s'" % path[0])
				continue
		for i in path.size() - 1:
			if not target.has(path[i]) or typeof(target[path[i]]) != TYPE_DICTIONARY:
				target[path[i]] = {}
			target = target[path[i]]
		target[path[path.size() - 1]] = value
