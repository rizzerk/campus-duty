class_name Upgrades
extends RefCounted
## Desk upgrades: small helpers bought with stars between days, kept for the rest of the season.
## The list, costs and effects live in data/upgrades.json. Stars earned so far, minus what the
## upgrades cost, is what's left to spend. `owned` is a list of upgrade ids in the order bought.

const EFFECTS := ["bench_seats", "drain_scale", "reset_autofill"]


static func all() -> Array:
	return GameData.json("upgrades")["upgrades"]


static func info(id: String) -> Dictionary:
	for upgrade: Dictionary in all():
		if upgrade["id"] == id:
			return upgrade
	return {}


static func exists(id: String) -> bool:
	return not info(id).is_empty()


static func cost(id: String) -> int:
	return int(info(id).get("cost", 0))


## Stars earned over the season so far (results: day -> shift summary, like GameState.results).
static func earned(results: Dictionary) -> int:
	var total := 0
	for number: Variant in results:
		total += int(results[number].get("stars", 0))
	return total


static func spent(owned: Array) -> int:
	var total := 0
	for id: Variant in owned:
		total += cost(str(id))
	return total


## Stars left to spend.
static func balance(results: Dictionary, owned: Array) -> int:
	return earned(results) - spent(owned)


static func can_buy(id: String, results: Dictionary, owned: Array) -> bool:
	return exists(id) and not owned.has(id) and balance(results, owned) >= cost(id)


## True when the stars left cover an upgrade not bought yet (the red dot on the Rewards button).
static func can_buy_any(results: Dictionary, owned: Array) -> bool:
	return all().any(func(upgrade: Dictionary) -> bool: return can_buy(upgrade["id"], results, owned))


## The owned list after buying id, or the same list if it can't be bought.
static func buy(id: String, results: Dictionary, owned: Array) -> Array:
	if not can_buy(id, results, owned):
		return owned.duplicate()
	var after := owned.duplicate()
	after.append(id)
	return after


## An owned list from a save file, checked: only known ids, each once, and never more than the
## stars earned would pay for (anything past that is dropped, last bought first).
static func clean(owned: Variant, results: Dictionary) -> Array:
	var kept: Array = []
	if not (owned is Array):
		return kept
	for id: Variant in owned:
		if id is String and exists(id) and not kept.has(id):
			kept.append(id)
	while not kept.is_empty() and balance(results, kept) < 0:
		kept.pop_back()
	return kept


## Extra seats on the Hold bench.
static func extra_seats(owned: Array) -> int:
	var seats := 0
	for id: Variant in owned:
		seats += int(info(str(id)).get("effect", {}).get("bench_seats", 0))
	return seats


## How fast the line's patience drains, as a share of the usual rate.
static func drain_scale(owned: Array) -> float:
	var scale := 1.0
	for id: Variant in owned:
		scale *= float(info(str(id)).get("effect", {}).get("drain_scale", 1.0))
	return scale


## Does the ISMIS reset tool type the student number in?
static func reset_autofill(owned: Array) -> bool:
	return owned.any(func(id: Variant) -> bool: return bool(info(str(id)).get("effect", {}).get("reset_autofill", false)))
