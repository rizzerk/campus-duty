class_name ScriptedLine
extends RefCounted
## A day whose students are written out in data instead of rolled: the Quick Season's mixed days
## (each day's "line" in data/quick_season.json). Each entry says what that student brings, and
## the generator builds a student who has exactly that, so the day plays the same for everyone and
## every problem it is meant to show is really there. The line comes in the order written (no line
## director). Pure and seeded, like StudentGen.
##
## An entry's keys, all optional:
##   problems  exactly the problems they have; leave it out (or []) for nothing wrong
##   visit     what they came for; otherwise the first of the day's visits all their problems allow
##   year      their year level; otherwise 1 on a first_year visit, 4 on a graduation_clearance,
##             else a seeded pick from the day's "years"
##   program   program code from students.json; otherwise a seeded pick, from outside the day's
##             department list for wrong_department and from inside it for anyone else adjusting
##   course    course codes, one of which they ask for (enroll_subject and add_subject visits)
##   trait     a trait from traits.json (kapit brings its favor along)
##   favor     a favor from favors.json
##   no_id     true when they come without their ID card
##   priority  "grad" or "pwd", so they can be called out of turn
##   regular   a regular's id from events.json: they come as that regular, with their own program
##             and year, saying "ceb" and "en" (which may use {course}, {section} and {id}). A
##             regular never has a trait or favor, and their priority comes from events.json, so
##             trait, favor and priority are ignored on a regular's entry
##   tip       a one-line tip shown when they first reach the window

## Seeds tried per entry for an exact match. Entry i searches its own block of seeds, so lines of
## up to MAX_ENTRIES students stay clear of the next day's seeds (day * 1000).
const SEARCH_LIMIT := 60
const MAX_ENTRIES := 16


static func has_line(day: int) -> bool:
	return GameData.day(day).has("line")


## The day's students, in the order written.
static func students(day: int, base_seed: int) -> Array:
	var entries: Array = GameData.day(day)["line"]
	if entries.size() > MAX_ENTRIES:
		push_warning("ScriptedLine: day %d lists %d students; only the first %d come" % [day, entries.size(), MAX_ENTRIES])
		entries = entries.slice(0, MAX_ENTRIES)
	var list: Array = []
	for i in entries.size():
		list.append(make(entries[i], day, base_seed * 100000 + day * 1000 + i * SEARCH_LIMIT))
	return list


## One student for this entry. Tries SEARCH_LIMIT seeds from first_seed for one with exactly the
## entry's problems (and one of its courses); tests check every Quick Season entry finds one.
static func make(entry: Dictionary, day: int, first_seed: int) -> Dictionary:
	var wanted := _sorted(entry.get("problems", []))
	var regular := regular_info(String(entry.get("regular", "")))
	var rng := RandomNumberGenerator.new()
	rng.seed = first_seed
	var year := int(regular["year"]) if not regular.is_empty() else int(entry.get("year", 0))
	var visit := String(entry.get("visit", _visit_for(day, wanted, year)))
	if year == 0:
		year = _year_for(rng, day, visit)
	var program := String(regular["program"]) if not regular.is_empty() else String(entry.get("program", _program_for(rng, day, visit, wanted)))
	var pin := {
		"program": program,
		"year": year,
		"visit": visit,
		"problems": wanted.filter(func(id: String) -> bool: return id != StudentGen.WRONG_DEPARTMENT),
	}
	var courses: Array = entry.get("course", [])
	var student := {}
	var found := false
	for j in SEARCH_LIMIT:
		student = StudentGen.make(first_seed + j, day, [], pin)
		if _sorted(student["problems"]) == wanted and (courses.is_empty() or courses.has(student["request"].get("course", ""))):
			found = true
			break
	if not found:
		push_warning("ScriptedLine: day %d has no student with %s in %d seeds; check the entry" % [day, wanted, SEARCH_LIMIT])
	_dress(student, entry, regular)
	return student


## The regular with this id from events.json, or {}.
static func regular_info(id: String) -> Dictionary:
	if id == "":
		return {}
	for regular: Dictionary in GameData.json("events")["regulars"]:
		if regular["id"] == id:
			return regular
	return {}


## Everything the entry sets besides the problems: who they are, what they bring and say.
static func _dress(student: Dictionary, entry: Dictionary, regular: Dictionary) -> void:
	# Nothing rolled by chance stays: only what the entry asks for.
	student["trait"] = ""
	student["favor"] = ""
	if not regular.is_empty():
		var appearance := entry.duplicate()
		appearance["force_no_id"] = bool(entry.get("no_id", false))
		ShiftEvents.apply_regular(student, regular, appearance)
	else:
		student["priority"] = String(entry.get("priority", ""))
		if entry.has("trait"):
			StudentGen.give_trait(student, String(entry["trait"]))
		if entry.has("favor"):
			student["favor"] = String(entry["favor"])
		if bool(entry.get("no_id", false)) and not student["papers"].is_empty() and student["papers"][0]["form"] == "id_card":
			student["papers"].remove_at(0)
			student["no_id"] = true
			student["harmless"].clear()
		StudentGen.retell(student)
	if entry.has("tip"):
		student["tip"] = String(entry["tip"])


## The first of the day's visits that every problem can happen on and that suits the year (0 for
## any year), or the day's first visit.
static func _visit_for(day: int, problems: Array, year: int) -> String:
	var visits: Array = GameData.day(day)["visits"].keys()
	for visit: String in visits:
		if year != 0 and not StudentGen.visit_fits_year(visit, year):
			continue
		if problems.all(func(id: String) -> bool: return GameData.problem(id)["visits"].has(visit)):
			return visit
	return String(visits[0])


static func _year_for(rng: RandomNumberGenerator, day: int, visit: String) -> int:
	match visit:
		"first_year":
			return 1
		"graduation_clearance":
			return 4
	var years: Array = GameData.day(day)["years"]
	return int(years[rng.randi_range(0, years.size() - 1)])


## A program code: from outside the day's department list for a wrong_department student, from
## inside it for anyone else adjusting a subject that day, from all programs otherwise.
static func _program_for(rng: RandomNumberGenerator, day: int, visit: String, problems: Array) -> String:
	var programs: Array = GameData.json("students")["programs"]
	var allowed: Array = GameData.day(day).get("departments", [])
	var pool := programs
	if not allowed.is_empty() and GameData.problem(StudentGen.WRONG_DEPARTMENT)["visits"].has(visit):
		var outside := problems.has(StudentGen.WRONG_DEPARTMENT)
		pool = programs.filter(func(program: Dictionary) -> bool: return allowed.has(program["department"]) != outside)
		if pool.is_empty():
			pool = programs
	return String(pool[rng.randi_range(0, pool.size() - 1)]["code"])


static func _sorted(problems: Array) -> Array:
	var copy := problems.duplicate()
	copy.sort()
	return copy
