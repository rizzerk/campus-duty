extends SceneTree
## Run: godot --headless --path . --script res://tests/test_upgrades.gd
## Desk upgrades: the data is sound, stars only buy what they cover, saves can't cheat, and each
## upgrade does what its card says (and nothing without it).

const STEP := 0.25

var _failures: int = 0


## The root window only joins the tree on the first frame, and the reset tool needs it.
func _init() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	_test_data_is_well_formed()
	_test_balance_and_buying()
	_test_clean_saved_lists()
	_test_save_round_trip()
	_test_folding_chair_adds_a_seat()
	_test_desk_fan_slows_the_drain()
	_test_barcode_scanner_types_the_number()
	print("upgrades: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)


## A season of `days` days with the given stars each.
func _season(stars: Array) -> Dictionary:
	var results := {}
	for i in stars.size():
		results[i + 1] = { "stars": stars[i] }
	return results


func _test_data_is_well_formed() -> void:
	var data: Dictionary = GameData.json("upgrades")
	for key: String in ["title", "subtitle", "balance", "buy", "owned", "short", "desk", "empty_desk", "button", "close"]:
		_check(String(data["screen"].get(key, "")) != "", "the pop-up has its '%s' text" % key)
	_check("{stars}" in data["screen"]["balance"], "the balance shows the stars")
	_check("{missing}" in data["screen"]["short"], "a card says how many stars are missing")
	var list := Upgrades.all()
	# The pop-up buys with the 1, 2 and 3 keys.
	_check(list.size() >= 1 and list.size() <= 3, "one to three upgrades (got %d)" % list.size())
	var ids := {}
	for upgrade: Dictionary in list:
		var id: String = upgrade.get("id", "")
		_check(id != "" and not ids.has(id), "upgrade ids are set and unique (%s)" % id)
		ids[id] = true
		_check(String(upgrade.get("name", "")) != "" and String(upgrade.get("text", "")) != "", "%s has a name and a card text" % id)
		_check(int(upgrade.get("cost", 0)) > 0, "%s costs at least one star" % id)
		_check(ResourceLoader.exists("res://art/upgrades/%s.png" % upgrade.get("art", id)), "%s has its picture" % id)
		var effect: Dictionary = upgrade.get("effect", {})
		_check(not effect.is_empty(), "%s does something" % id)
		for key: String in effect:
			_check(key in Upgrades.EFFECTS, "%s's effect '%s' is one the game knows" % [id, key])
	# Everything together must still be affordable in a season (3 stars a day at most).
	var days: Dictionary = GameData.days()
	var most := 3 * (int(days["last_day"]) - int(days["first_day"]))
	_check(Upgrades.spent(ids.keys()) <= most, "a great season can buy everything before its last day")


func _test_balance_and_buying() -> void:
	var results := _season([3, 2, 1])
	_check(Upgrades.earned(results) == 6, "earned adds up the days' stars")
	_check(Upgrades.balance(results, []) == 6, "nothing bought, everything to spend")
	_check(Upgrades.balance(results, ["barcode_scanner"]) == 3, "the scanner costs 3")
	_check(Upgrades.can_buy("barcode_scanner", results, []), "6 stars buy the scanner")
	var owned := Upgrades.buy("barcode_scanner", results, [])
	_check(owned == ["barcode_scanner"], "buying adds it")
	_check(not Upgrades.can_buy("barcode_scanner", results, owned), "it can't be bought twice")
	_check(Upgrades.buy("barcode_scanner", results, owned) == owned, "buying it again changes nothing")
	_check(not Upgrades.can_buy("folding_chair", results, owned), "3 stars left don't buy the 4-star chair")
	_check(Upgrades.buy("folding_chair", results, owned) == owned, "so buying it changes nothing")
	_check(not Upgrades.can_buy("gold_desk", results, []), "an unknown upgrade can't be bought")
	var start: Array = []
	Upgrades.buy("barcode_scanner", results, start)
	_check(start.is_empty(), "buy returns a new list and leaves the old one alone")
	_check(Upgrades.can_buy("desk_fan", _season([3, 2]), []), "exactly enough stars is enough")
	_check(not Upgrades.can_buy_any(_season([2]), []), "2 stars buy nothing: no dot on the Rewards button")
	_check(Upgrades.can_buy_any(_season([3]), []), "3 stars buy the scanner: the dot shows")
	_check(not Upgrades.can_buy_any(_season([3, 3, 3, 3]), ["barcode_scanner", "folding_chair", "desk_fan"]), "nothing left to buy, no dot")


## A save file is player-editable; whatever is in it, the list that comes back is one the stars pay for.
func _test_clean_saved_lists() -> void:
	var results := _season([3, 3, 3])
	_check(Upgrades.clean(null, results) == [], "no list, no upgrades")
	_check(Upgrades.clean("desk_fan", results) == [], "a string isn't a list")
	_check(Upgrades.clean(["desk_fan", 5, "gold_desk"], results) == ["desk_fan"], "unknown ids and non-text are dropped")
	_check(Upgrades.clean(["desk_fan", "desk_fan"], results) == ["desk_fan"], "an upgrade is kept once")
	_check(Upgrades.clean(["barcode_scanner", "folding_chair", "desk_fan"], results) == ["barcode_scanner", "folding_chair"],
			"what the stars can't cover is dropped, last bought first")
	_check(Upgrades.clean(["desk_fan"], {}) == [], "no stars, no upgrades")


func _test_save_round_trip() -> void:
	var results := _season([3, 3, 2])
	var packed := SaveSlots.pack(3, 42, results, 1700000000, ["folding_chair", "barcode_scanner"])
	var save := SaveSlots.unpack(JSON.parse_string(JSON.stringify(packed)))
	_check(save["upgrades"] == ["folding_chair", "barcode_scanner"], "upgrades come back with the season, in order (got %s)" % [save["upgrades"]])
	var old := packed.duplicate(true)
	old.erase("upgrades")
	_check(SaveSlots.unpack(JSON.parse_string(JSON.stringify(old)))["upgrades"] == [], "a save from before upgrades has none")
	var greedy := packed.duplicate(true)
	greedy["upgrades"] = ["desk_fan", "folding_chair", "barcode_scanner"]
	_check(SaveSlots.unpack(JSON.parse_string(JSON.stringify(greedy)))["upgrades"] == ["desk_fan"],
			"an edited save can't own more than its stars buy")


## A student whose call is Hold during the advisers' break (day 7).
func _hold_student(number: int) -> Dictionary:
	var student := {}
	for seed_value in 5000:
		student = StudentGen.make(seed_value, 7)
		if student["problems"] == ["missing_signature"]:
			break
	student["number"] = number
	return student


func _test_folding_chair_adds_a_seat() -> void:
	var plain := ShiftState.new(7, 1)
	var chair := ShiftState.new(7, 1, ["folding_chair"])
	_check(plain.bench_seats() == ShiftState.BENCH_SEATS, "the bench has its usual seats without the chair")
	_check(chair.bench_seats() == ShiftState.BENCH_SEATS + 1, "the chair adds one seat")
	for shift: ShiftState in [plain, chair]:
		shift.minute = 160.0
		for i in ShiftState.BENCH_SEATS:
			shift.bench.append(_hold_student(900 + i))
		shift.current = _hold_student(999)
	_check(plain.bench_full(), "three on the bench is full without the chair")
	_check(plain.act("hold").get("error", "") == "bench_full", "so a fourth can't be held")
	_check(not chair.bench_full(), "with the chair three isn't full")
	var result := chair.act("hold")
	_check(result.get("outcome", "") == "held" and chair.bench.size() == 4, "the fourth sits on the chair (got %s)" % [result.get("outcome", result)])
	_check(chair.bench_full(), "and then the bench is full")


func _test_desk_fan_slows_the_drain() -> void:
	var plain := ShiftState.new(2, 7)
	var fan := ShiftState.new(2, 7, ["desk_fan"])
	var start := plain.patience
	_check(is_equal_approx(fan.patience, start), "the fan doesn't change starting patience")
	for i in 80:
		plain.tick(STEP)
		fan.tick(STEP)
	var plain_drop := start - plain.patience
	var fan_drop := start - fan.patience
	_check(plain_drop > 0.0, "patience drains without the fan")
	_check(is_equal_approx(fan_drop, plain_drop * 0.9), "the fan drains it 10%% slower (%.3f vs %.3f)" % [fan_drop, plain_drop])
	_check(plain.line.size() == fan.line.size(), "the fan doesn't change who turns up")


func _test_barcode_scanner_types_the_number() -> void:
	var student := {}
	for seed_value in 500:
		student = StudentGen.make(seed_value, 2, ["ismis_login"])
		if not student["no_id"]:
			break
	var number: String = student["record"]["id_number"]
	_check(ResetTool.scanned_number(student) == number, "the scanner reads the number off the ID card")
	var no_id := student.duplicate(true)
	no_id["papers"] = no_id["papers"].filter(func(paper: Dictionary) -> bool: return paper.get("form", "") != "id_card")
	_check(ResetTool.scanned_number(no_id) == "", "no ID card, nothing to scan")
	_check(not Upgrades.reset_autofill([]), "no scanner, no autofill")
	_check(Upgrades.reset_autofill(["folding_chair", "barcode_scanner"]), "the scanner turns autofill on")
	var holder := Control.new()
	root.add_child(holder)
	var scanned := ResetTool.open(holder, student, true)
	_check(scanned._number.text == number and scanned._found, "with the scanner the tool opens with the account found")
	var typed := ResetTool.open(holder, student, false)
	_check(typed._number.text == "" and not typed._found, "without it the number box starts empty")
	var blank := ResetTool.open(holder, no_id, true)
	_check(blank._number.text == "" and not blank._found, "with no ID the scanner leaves the box empty")
	holder.queue_free()
