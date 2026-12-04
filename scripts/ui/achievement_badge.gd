class_name AchievementBadge
extends RefCounted
## An achievement's badge, from the Window 3 Badge Kit in art/achievements/ (one SVG per
## achievement id). Unearned badges are the same art in grey; a secret one is fainter still and
## shows "?" over it. An achievement without art falls back to its short text on a plain square.

const ART_PATH := "res://art/achievements/%s.svg"
const LOCKED_SHADER := preload("res://scripts/ui/badge_locked.gdshader")
const LOCKED_ALPHA := 0.6
const SECRET_ALPHA := 0.25

static var _locked_material: ShaderMaterial


static func art_path(id: String) -> String:
	return ART_PATH % id


static func make(item: Dictionary, is_open: bool, size: float = 64.0) -> Control:
	var path := art_path(str(item.get("id", "")))
	if not ResourceLoader.exists(path):
		return _text_badge(item, is_open, size)
	var secret: bool = item.get("hidden", false) and not is_open
	var badge := TextureRect.new()
	badge.texture = load(path)
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# Drawn at 2x and shown smaller, so let mipmaps smooth it rather than the pixel-art filter.
	badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	badge.custom_minimum_size = Vector2(size, size)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not is_open:
		badge.material = _locked()
		badge.modulate.a = SECRET_ALPHA if secret else LOCKED_ALPHA
	if secret:
		# The "?" sits over the badge as a sibling, so the badge's fade doesn't dim it.
		var holder := Control.new()
		holder.custom_minimum_size = badge.custom_minimum_size
		holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.add_child(badge)
		var mark := UiKit.label("?", int(size * 0.6), UiKit.INK)
		mark.set_anchors_preset(Control.PRESET_FULL_RECT)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		holder.add_child(mark)
		return holder
	return badge


## One shared material for every locked badge.
static func _locked() -> ShaderMaterial:
	if _locked_material == null:
		_locked_material = ShaderMaterial.new()
		_locked_material.shader = LOCKED_SHADER
	return _locked_material


## The old square badge, for an achievement that has no art yet.
static func _text_badge(item: Dictionary, is_open: bool, size: float) -> Control:
	var panel := PanelContainer.new()
	var fill := UiKit.GOLD if is_open else UiKit.DISABLED
	var edge := UiKit.GOLD_DARK if is_open else UiKit.SOFT
	panel.add_theme_stylebox_override("panel", UiKit.box(fill, 4, edge, 3 if is_open else 0))
	panel.custom_minimum_size = Vector2(size, size)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var secret: bool = item.get("hidden", false) and not is_open
	var text := UiKit.label("?" if secret else str(item.get("badge", "")), int(size * 0.42), UiKit.INK if is_open else UiKit.MUTED)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(text)
	return panel
