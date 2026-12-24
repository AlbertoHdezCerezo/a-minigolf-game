class_name LevelEditorButton
extends BaseButton
## A button of the level editor, drawn as its design sheet shows: a pill with words, or a
## round button with one icon when it has no words. It is an outline in the ink with nothing
## behind it; the pointer over it fills it faintly, and one that is on is filled with the
## ink and shows its words and icon in the surface colour. It reads its colours and its type
## from the theme it is under (see LevelEditorLook).

## What a button looks like when it is neither on nor under the pointer.
enum Look {
	## An outline with nothing behind it.
	OUTLINE,
	## An outline filled with the surface colour, for a button over the level.
	SURFACE,
	## Filled with the ink, for the one action that matters most.
	INK,
	## No outline: an icon or words alone.
	BARE,
}

const ICON_GAP: float = 6.0
const SIDE_WITH_ICON: float = 8.0
const SIDE: float = 10.0
const DOT_SIZE: float = 8.0
## How round the corners of a bare button's fill are.
const BARE_RADIUS: float = 6.0
## How many points draw one rounded corner of an outline.
const CORNER_POINTS: int = 9

## The words on the button. A button with none is round.
var text: String = "":
	set(value):
		text = value
		_changed()

## The icon before the words, or alone.
var icon: Texture2D:
	set(value):
		icon = value
		_changed()

## The key that does the same, after the words and fainter.
var key_hint: String = "":
	set(value):
		key_hint = value
		_changed()

var look: Look = Look.OUTLINE:
	set(value):
		look = value
		queue_redraw()

## How high the button is: a round one is as wide.
var height: float = 28.0:
	set(value):
		height = value
		_changed()

## The room at each side of a pill's words. An icon or a dot before them stands a little
## nearer the edge.
var side: float = SIDE:
	set(value):
		side = value
		_changed()

## The side of the icon.
var icon_size: float = 14.0:
	set(value):
		icon_size = value
		_changed()

var font_size: int = LevelEditorLook.CONTROL_SIZE:
	set(value):
		font_size = value
		_changed()

## The colour of a dot before the words, or clear for none.
var dot: Color = Color.TRANSPARENT:
	set(value):
		dot = value
		_changed()

## The colour that fills the button when it is on, in place of the ink: the red of erasing.
var on_color: Color = Color.TRANSPARENT:
	set(value):
		on_color = value
		queue_redraw()


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_changed()


func _get_minimum_size() -> Vector2:
	if is_round():
		return Vector2(height, height)
	var font: Font = get_theme_default_font()
	var width: float = _get_lead_side()
	if icon != null:
		width += icon_size + ICON_GAP
	if dot.a > 0.0:
		width += DOT_SIZE + ICON_GAP
	width += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	if not key_hint.is_empty():
		var hint_font: Font = LevelEditorLook.medium_of(self)
		if not text.is_empty():
			width += ICON_GAP
		width += hint_font.get_string_size(key_hint, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	return Vector2(ceilf(width + side), height)


## Whether the button is round: it has an icon and no words.
func is_round() -> bool:
	return text.is_empty() and key_hint.is_empty()


## Whether the button shows as on: held down, or a toggle that is on.
func is_on() -> bool:
	var mode: DrawMode = get_draw_mode()
	return mode == DRAW_PRESSED or mode == DRAW_HOVER_PRESSED


## The colour behind the button's words and icon, the way it is now.
func get_fill() -> Color:
	var ink: Color = LevelEditorLook.ink_of(self)
	var surface: Color = LevelEditorLook.surface_of(self)
	var is_under_pointer: bool = get_draw_mode() == DRAW_HOVER
	if is_on():
		return on_color if on_color.a > 0.0 else ink
	match look:
		Look.SURFACE:
			return surface.lerp(ink, LevelEditorLook.HOVER) if is_under_pointer else surface
		Look.INK:
			return ink.lerp(surface, LevelEditorLook.HOVER) if is_under_pointer else ink
		_:
			return Color(ink, LevelEditorLook.HOVER) if is_under_pointer else Color(ink, 0.0)


## The colour of the button's words and icon, the way it is now.
func get_content_color() -> Color:
	var ink: Color = LevelEditorLook.ink_of(self)
	if is_on():
		return Color.WHITE if on_color.a > 0.0 else LevelEditorLook.surface_of(self)
	return LevelEditorLook.surface_of(self) if look == Look.INK else ink


func _draw() -> void:
	var strength: float = LevelEditorLook.DISABLED if disabled else 1.0
	var box := Rect2(Vector2.ZERO, size)
	var radius: float = BARE_RADIUS if look == Look.BARE else minf(size.x, size.y) * 0.5
	var fill: Color = get_fill()
	if fill.a > 0.0:
		var back := StyleBoxFlat.new()
		back.bg_color = Color(fill, fill.a * strength)
		back.set_corner_radius_all(roundi(radius))
		back.anti_aliasing_size = 1.0
		draw_style_box(back, box)
	if look != Look.BARE:
		var line: Color = LevelEditorLook.ink_of(self)
		if is_on() and on_color.a > 0.0:
			line = on_color
		_draw_outline(box, radius, Color(line, strength))
	_draw_content(Color(get_content_color(), strength))


func _draw_content(color: Color) -> void:
	var middle: float = size.y * 0.5
	if is_round():
		if icon != null:
			var at: Vector2 = ((size - Vector2.ONE * icon_size) * 0.5).round()
			draw_texture_rect(icon, Rect2(at, Vector2.ONE * icon_size), false, color)
		return
	var font: Font = get_theme_default_font()
	var x: float = _get_lead_side()
	if icon != null:
		var corner := Vector2(x, roundf(middle - icon_size * 0.5))
		draw_texture_rect(icon, Rect2(corner, Vector2.ONE * icon_size), false, color)
		x += icon_size + ICON_GAP
	if dot.a > 0.0:
		draw_circle(Vector2(x + DOT_SIZE * 0.5, middle), DOT_SIZE * 0.5, dot, true, -1.0, true)
		x += DOT_SIZE + ICON_GAP
	var baseline: float = roundf(
		middle + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	)
	if not text.is_empty():
		draw_string(
			font, Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color
		)
		x += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x + ICON_GAP
	if not key_hint.is_empty():
		draw_string(
			LevelEditorLook.medium_of(self),
			Vector2(x, baseline),
			key_hint,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			font_size,
			Color(color, color.a * LevelEditorLook.HINT)
		)


## The outline, drawn inside the button's edge so it is not cut.
func _draw_outline(box: Rect2, radius: float, color: Color) -> void:
	var inset: float = LevelEditorLook.OUTLINE * 0.5
	var points: PackedVector2Array = rounded_outline(box.grow(-inset), radius - inset)
	points.append(points[0])
	draw_polyline(points, color, LevelEditorLook.OUTLINE, true)


## The outline of [param box] with its corners rounded by [param radius], as points:
## CORNER_POINTS of them a corner, clockwise from the top right one.
static func rounded_outline(box: Rect2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var corner: float = clampf(radius, 0.0, minf(box.size.x, box.size.y) * 0.5)
	var centres: Array[Vector2] = [
		box.position + Vector2(box.size.x - corner, corner),
		box.end - Vector2(corner, corner),
		box.position + Vector2(corner, box.size.y - corner),
		box.position + Vector2(corner, corner),
	]
	for index: int in centres.size():
		for step: int in CORNER_POINTS:
			var angle: float = (index - 1 + float(step) / (CORNER_POINTS - 1)) * PI * 0.5
			points.append(centres[index] + Vector2(cos(angle), sin(angle)) * corner)
	return points


func _has_lead() -> bool:
	return icon != null or dot.a > 0.0


## The room before the button's content.
func _get_lead_side() -> float:
	return side - (SIDE - SIDE_WITH_ICON) if _has_lead() else side


func _changed() -> void:
	update_minimum_size()
	queue_redraw()
