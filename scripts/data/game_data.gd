class_name GameData
extends RefCounted
## Loads and caches the JSON files in data/ so content stays editable without touching code.

## The full ten-day season (data/days.json) and the short demo season (data/quick_season.json).
## Both have the same shape: first_day, last_day and days.
const FULL_SEASON := "days"
const QUICK_SEASON := "quick_season"

static var _cache: Dictionary = {}
## The season being played. GameState switches it when a season starts; every day lookup
## (day(), days()) reads from it, so the shift, memo, rulebook and report work the same in both.
static var _season: String = FULL_SEASON


static func json(file_name: String) -> Variant:
	if not _cache.has(file_name):
		var path := "res://data/%s.json" % file_name
		_cache[file_name] = JSON.parse_string(FileAccess.get_file_as_string(path))
	return _cache[file_name]


## Switches between FULL_SEASON and QUICK_SEASON. Anything else is ignored.
static func use_season(season: String) -> void:
	if season in [FULL_SEASON, QUICK_SEASON]:
		_season = season


## The season being played: first_day, last_day and days.
static func days() -> Dictionary:
	return json(_season)


## True while the Quick Season is being played.
static func is_quick() -> bool:
	return _season == QUICK_SEASON


static func day(number: int) -> Dictionary:
	return days()["days"][str(number)]


## The problems that can come up on a day: the ones its "problems" roll can pick, or, on a day
## with a scripted "line" (the Quick Season), every problem a student in that line has.
static func day_problems(number: int) -> Array:
	var info := day(number)
	if not info.has("line"):
		return info.get("problems", {}).keys()
	var found: Array = []
	for entry: Dictionary in info["line"]:
		for id: String in entry.get("problems", []):
			if not found.has(id):
				found.append(id)
	return found


static func balance(key: String) -> float:
	return float(json("balance")[key])


static func problem(id: String) -> Dictionary:
	return json("problems")[id]
