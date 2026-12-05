class_name Settings
extends RefCounted
## Player settings: audio (music & sound effects volume/mute) and comfort (reduced motion, screen
## shake). Saved to user://settings.json. The file is treated as untrusted: it is JSON, never
## ConfigFile or str_to_var (those can build objects with scripts while parsing), and a missing
## file, a wrong type or a broken file falls back to the defaults and never crashes the game.

const PATH := "user://settings.json"
const DEFAULT_BGM_VOLUME := 0.8
const DEFAULT_SFX_VOLUME := 1.0
## Music sits slightly quieter than SFX at 100% so stamps and bells always cut through.
const BGM_BASE_DB := -6.0

## No shake, no particles, no hit stop; pops appear without moving.
static var reduced_motion: bool = false
## Screen shake on its own, for players who like motion but not shaking.
static var screen_shake: bool = true
static var bgm_volume: float = DEFAULT_BGM_VOLUME
static var sfx_volume: float = DEFAULT_SFX_VOLUME
static var bgm_muted: bool = false
static var sfx_muted: bool = false

static var _loaded: bool = false


## Reads the settings once per run. Safe to call often.
static func ensure_loaded(path: String = PATH) -> void:
	if _loaded:
		return
	_loaded = true
	load_from(path)


static func reset_defaults() -> void:
	reduced_motion = false
	screen_shake = true
	bgm_volume = DEFAULT_BGM_VOLUME
	sfx_volume = DEFAULT_SFX_VOLUME
	bgm_muted = false
	sfx_muted = false
	apply_audio()


## Replaces the current settings with the file's, keeping the defaults for anything missing or
## of the wrong type. Returns false if the file was missing or unreadable.
static func load_from(path: String) -> bool:
	reset_defaults()
	if not FileAccess.file_exists(path):
		return false
	# JSON.parse (not parse_string) so a broken file is refused quietly instead of logging errors.
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = json.data
	reduced_motion = _read_bool(data, "reduced_motion", false)
	screen_shake = _read_bool(data, "screen_shake", true)
	bgm_volume = _read_volume(data, "bgm_volume", DEFAULT_BGM_VOLUME)
	sfx_volume = _read_volume(data, "sfx_volume", DEFAULT_SFX_VOLUME)
	bgm_muted = _read_bool(data, "bgm_muted", false)
	sfx_muted = _read_bool(data, "sfx_muted", false)
	apply_audio()
	return true


## Writes the settings. A failed save only loses them for the next run, so it warns and goes on.
static func save_to(path: String = PATH) -> bool:
	apply_audio()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Settings: could not save to %s" % path)
		return false
	file.store_string(JSON.stringify({
		"reduced_motion": reduced_motion,
		"screen_shake": screen_shake,
		"bgm_volume": snappedf(bgm_volume, 0.01),
		"sfx_volume": snappedf(sfx_volume, 0.01),
		"bgm_muted": bgm_muted,
		"sfx_muted": sfx_muted,
	}))
	file.close()
	return true


## Pushes the current volume and mute settings to Sfx immediately.
static func apply_audio() -> void:
	Sfx.sfx_muted = sfx_muted or sfx_volume <= 0.001
	Sfx.volume_db = linear_to_db(maxf(sfx_volume, 0.001))
	Sfx.bgm_muted = bgm_muted or bgm_volume <= 0.001
	Sfx.bgm_volume_db = linear_to_db(maxf(bgm_volume, 0.001)) + BGM_BASE_DB
	Sfx.refresh_bgm()


## Shake is allowed only when the player wants it and hasn't asked for reduced motion.
static func shake_allowed() -> bool:
	ensure_loaded()
	return screen_shake and not reduced_motion


static func motion_allowed() -> bool:
	ensure_loaded()
	return not reduced_motion


static func _read_bool(data: Dictionary, key: String, fallback: bool) -> bool:
	var value: Variant = data.get(key, fallback)
	return value if value is bool else fallback


static func _read_volume(data: Dictionary, key: String, fallback: float) -> float:
	var value: Variant = data.get(key, fallback)
	if (value is float or value is int) and is_finite(float(value)):
		return clampf(float(value), 0.0, 1.0)
	return fallback
