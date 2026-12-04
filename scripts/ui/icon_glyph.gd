class_name IconGlyph
extends Control
## A small pixel-art symbol drawn in code, laid over a button that shows a symbol instead of a word:
## the Pause and Rulebook buttons on a phone. The game font has no symbol glyphs, so these are
## drawn from rectangles, in the same hard-edged style as the rest of the window. Taps go through
## to the button underneath, and the symbol sinks with the button when it's pressed, like a label.

## How much bigger than the drawing below the symbol shows, so it reads on a phone.
const SCALE := 1.4
## How far a pressed button's face moves (UiKit's pressed button art sits 3 px lower and righter).
const PRESS_SHIFT := Vector2(3, 3)

## "pause" (two bars) or "book" (an open book, the SA Handbook).
var kind: String = "pause"
var color: Color = UiKit.INK


static func on(button: Button, symbol: String, ink: Color = UiKit.INK) -> IconGlyph:
	var glyph := IconGlyph.new()
	glyph.kind = symbol
	glyph.color = ink
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(glyph)
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.button_down.connect(glyph.queue_redraw)
	button.button_up.connect(glyph.queue_redraw)
	return glyph


func _draw() -> void:
	# Centered, a little up so it sits on the button's face above its shadow.
	var center := (size / 2.0 - Vector2(1, 2)).floor()
	var button := get_parent() as Button
	if button != null and button.is_pressed():
		center += PRESS_SHIFT
	draw_set_transform(center, 0.0, Vector2(SCALE, SCALE))
	match kind:
		"pause":
			draw_rect(Rect2(-11, -12, 8, 24), color)
			draw_rect(Rect2(3, -12, 8, 24), color)
		"book":
			# A cover under two pages, a spine between them, three lines of text on each page.
			draw_rect(Rect2(-20, -11, 40, 25), color)
			for side: int in [-1, 1]:
				var page := Rect2(1 if side > 0 else -18, -13, 17, 24)
				draw_rect(page, UiKit.CREAM)
				draw_rect(page, color, false, 2.0)
				for line in 3:
					draw_rect(Rect2(page.position.x + 4, page.position.y + 6 + line * 5, 9, 2), color)
			draw_rect(Rect2(-1, -14, 2, 28), color)
	draw_set_transform(Vector2.ZERO)
