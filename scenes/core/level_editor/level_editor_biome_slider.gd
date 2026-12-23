class_name LevelEditorBiomeSlider
extends Range
## A slider of the biome editor, as its design sheet draws it: a track that shows the colours
## the slider would give, with a thin ring in the ink, and a round knob in the colour it
## gives now. A press anywhere on it moves the knob there, and a drag moves it along.

## The slider was pressed, whether or not that moved it.
signal grabbed

const WIDTH: float = 112.0
const HEIGHT: float = 22.0
const TRACK_HEIGHT: float = 6.0
const RING_WIDTH: float = 1.0
const KNOB_SIZE: float = 14.0
const KNOB_BORDER: float = 2.0
## How far apart the track's colours are worked out, along it and round its ends.
const STRIP: float = 2.0
const END_STRIP: float = 0.25

## The colours along the track, evenly spaced from its start to its end.
var track: PackedColorArray = [Color.WHITE]:
	set(value):
		track = value
		queue_redraw()

## The colour inside the knob.
var knob: Color = Color.WHITE:
	set(value):
		knob = value
		queue_redraw()

var _is_held: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	value_changed.connect(queue_redraw.unbind(1))
	changed.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		_is_held = button.pressed
		if button.pressed:
			grabbed.emit()
			_move_to(button.position.x)
		accept_event()
	elif motion != null and _is_held:
		_move_to(motion.position.x)
		accept_event()


## The colour of the track at [param part] of its length, from 0 at its start to 1 at its
## end.
func get_track_color(part: float) -> Color:
	if track.is_empty():
		return Color.WHITE
	var at: float = clampf(part, 0.0, 1.0) * (track.size() - 1)
	var before: int = mini(floori(at), track.size() - 1)
	var after: int = mini(before + 1, track.size() - 1)
	return track[before].lerp(track[after], at - before)


## Where the middle of the knob is.
func get_knob_position() -> Vector2:
	return Vector2(ratio * size.x, size.y * 0.5)


func _draw() -> void:
	var ink: Color = LevelEditorLook.ink_of(self)
	var top: float = (size.y - TRACK_HEIGHT) * 0.5
	_draw_track(top)
	var ring: Rect2 = Rect2(0.0, top, size.x, TRACK_HEIGHT).grow(RING_WIDTH * 0.5)
	var points: PackedVector2Array = LevelEditorButton.rounded_outline(ring, ring.size.y * 0.5)
	points.append(points[0])
	draw_polyline(points, ink, RING_WIDTH, true)
	var middle: Vector2 = get_knob_position()
	draw_circle(middle, KNOB_SIZE * 0.5, ink, true, -1.0, true)
	draw_circle(middle, KNOB_SIZE * 0.5 - KNOB_BORDER, Color(knob, 1.0), true, -1.0, true)


## The track is a bar with round ends, drawn as strips so each takes its own colour.
func _draw_track(top: float) -> void:
	var radius: float = TRACK_HEIGHT * 0.5
	var middle: float = top + radius
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var strips: int = -1
	var x: float = 0.0
	while x <= size.x:
		# How far the round end is from here: none along the straight part.
		var inset: float = maxf(maxf(radius - x, x - (size.x - radius)), 0.0)
		var half: float = sqrt(maxf(radius * radius - inset * inset, 0.0))
		var color: Color = get_track_color(x / size.x)
		points.append(Vector2(x, middle - half))
		points.append(Vector2(x, middle + half))
		colors.append(color)
		colors.append(color)
		strips += 1
		x += STRIP if x >= radius and x + STRIP <= size.x - radius else END_STRIP
	for strip: int in strips:
		var first: int = strip * 2
		indices.append_array([first, first + 1, first + 2, first + 1, first + 3, first + 2])
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)


func _move_to(x: float) -> void:
	ratio = clampf(x / maxf(size.x, 1.0), 0.0, 1.0)
