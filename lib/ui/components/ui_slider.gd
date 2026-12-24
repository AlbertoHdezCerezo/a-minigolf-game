class_name UiSlider
extends Control
## A value on a track: a depth, a part of a colour, a zoom. A press anywhere on it moves
## the knob there and a drag moves it along, through its DraggableControl, which whoever
## wires the UI gives a router (ARC-11). A drag that is called off puts the value back, so
## its owner can make one change of a whole drag. The wheel does not move it. A value given
## from code is shown and says nothing. ARC-21, ARC-11, PLAT-11.

## A finger went down on it.
signal drag_started
## The player moved the knob.
signal value_changed(value: float)
## The finger is no longer down. Not kept, the drag was called off and the value is what
## it was when the drag started.
signal drag_ended(is_kept: bool)

## How wide the strips of a track of colours are, along it and in its round ends.
const STRIP: float = 2.0
const END_STRIP: float = 0.25

## The value at the left end.
@export var min_value: float = 0.0:
	set(value):
		min_value = value
		queue_redraw()
## The value at the right end.
@export var max_value: float = 1.0:
	set(value):
		max_value = value
		queue_redraw()
## The steps the value moves in: 0 is any value.
@export var step: float = 0.0
## The value it shows.
@export var value: float = 0.0:
	set(new_value):
		value = clampf(new_value, min_value, max_value)
		queue_redraw()
## Whether it is faint and cannot be moved.
@export var is_disabled: bool = false:
	set(new_value):
		is_disabled = new_value
		if is_node_ready():
			_press.enabled = not is_disabled
		queue_redraw()
## The colours along its track, if it shows what each place would give. Without them the
## track is one quiet line.
@export var track: Gradient:
	set(new_value):
		track = new_value
		queue_redraw()
## The colour inside the knob over a track of colours.
@export var knob_fill: Color = Color.WHITE:
	set(new_value):
		knob_fill = new_value
		queue_redraw()

@export_group("Measures")
## How thick the line of its track is.
@export_range(1.0, 8.0, 0.5, "suffix:px") var track_width: float = 2.0
## How thick a track of colours is.
@export_range(1.0, 16.0, 0.5, "suffix:px") var colour_track_width: float = 6.0
## How wide its knob is.
@export_range(4.0, 32.0, 1.0, "suffix:px") var knob_size: float = 12.0
## How wide its knob is over a track of colours.
@export_range(4.0, 32.0, 1.0, "suffix:px") var colour_knob_size: float = 14.0
## How thick the ink around the colour inside that knob is.
@export_range(0.5, 4.0, 0.5, "suffix:px") var knob_border: float = 2.0
## How much larger its knob is while it is held.
@export_range(1.0, 2.0, 0.05) var held_knob_scale: float = 1.25
## How thick the ring around a track of colours is.
@export_range(0.5, 4.0, 0.5, "suffix:px") var ring_width: float = 1.0

var _value_before: float = 0.0
## How far the knob has grown under a finger: 0 at rest, 1 held.
var _grip: float = 0.0
var _gripping: Tween

@onready var _press: DraggableControl = %Press


func _init() -> void:
	# It passes the pointer's events on, so the router still gets the press.
	mouse_filter = MOUSE_FILTER_PASS


func _ready() -> void:
	_press.enabled = not is_disabled
	_press.add_to_group(UiScrollArea.KEEPS_DRAG)
	_press.drag_started.connect(_on_press_drag_started)
	_press.drag_moved.connect(_on_press_drag_moved)
	_press.drag_ended.connect(_on_press_drag_ended)
	_press.drag_cancelled.connect(_on_press_drag_cancelled)


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


func _draw() -> void:
	var ink: Color = _ink(UiThemeConfig.INK_FAINT if is_disabled else UiThemeConfig.INK_MAIN)
	var middle: float = size.y / 2.0
	var knob_at := Vector2(get_knob_x(), middle)
	var grown: float = lerpf(1.0, held_knob_scale, _grip)
	if track == null:
		var line: Color = _ink(UiThemeConfig.INK_FAINT if is_disabled else UiThemeConfig.INK_QUIET)
		# A box on whole pixels: a smoothed line is soft along its whole length.
		var top_edge: float = roundf(middle - track_width / 2.0)
		# The line stops at the knob: under a see-through knob it would show as a darker
		# bar across it.
		var reach: float = knob_size / 2.0 * grown
		var left_end: float = maxf(knob_at.x - reach, 0.0)
		var right_start: float = minf(knob_at.x + reach, size.x)
		draw_rect(Rect2(0.0, top_edge, left_end, track_width), line)
		draw_rect(Rect2(right_start, top_edge, size.x - right_start, track_width), line)
		draw_circle(knob_at, reach, ink, true, -1.0, true)
		return
	var top: float = middle - colour_track_width / 2.0
	_draw_colours(top)
	var ring: Rect2 = Rect2(0.0, top, size.x, colour_track_width).grow(ring_width / 2.0)
	var points: PackedVector2Array = UiPanel.outline_of(ring, ring.size.y / 2.0)
	points.append(points[0])
	draw_polyline(points, ink, ring_width, true)
	var radius: float = colour_knob_size / 2.0 * grown
	draw_circle(knob_at, radius, ink, true, -1.0, true)
	var inside: float = maxf(radius - knob_border, 0.0)
	draw_circle(knob_at, inside, Color(knob_fill, 1.0), true, -1.0, true)


## Draws its track of colours from [param top] down, with round ends: in strips that
## blend from one colour to the next, narrow ones where an end curves.
func _draw_colours(top: float) -> void:
	var radius: float = colour_track_width / 2.0
	var middle: float = top + radius
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var x: float = 0.0
	while x <= size.x:
		# How far into a round end this place is: not at all along the straight part.
		var inset: float = maxf(maxf(radius - x, x - (size.x - radius)), 0.0)
		var half: float = sqrt(maxf(radius * radius - inset * inset, 0.0))
		var colour: Color = track.sample(x / maxf(size.x, 1.0))
		points.append_array([Vector2(x, middle - half), Vector2(x, middle + half)])
		colours.append_array([colour, colour])
		x += STRIP if x >= radius and x + STRIP <= size.x - radius else END_STRIP
	for strip: int in points.size() / 2 - 1:
		var first: int = strip * 2
		indices.append_array([first, first + 1, first + 2, first + 1, first + 3, first + 2])
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colours)


## Returns where the middle of its knob is, in its own pixels.
func get_knob_x() -> float:
	var knob: float = _knob_width()
	var room: float = maxf(size.x - knob, 0.0)
	var share: float = inverse_lerp(min_value, max_value, value) if max_value > min_value else 0.0
	return knob / 2.0 + room * share


## How wide the knob it shows is: a track of colours has its own.
func _knob_width() -> float:
	return knob_size if track == null else colour_knob_size


## Moves the knob under [param screen_position], and says so if that changes the value.
func _move_to(screen_position: Vector2) -> void:
	var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * screen_position
	var knob: float = _knob_width()
	var room: float = maxf(size.x - knob, 1.0)
	var share: float = clampf((at.x - knob / 2.0) / room, 0.0, 1.0)
	var moved: float = lerpf(min_value, max_value, share)
	if step > 0.0:
		moved = clampf(min_value + snappedf(moved - min_value, step), min_value, max_value)
	if is_equal_approx(moved, value):
		return
	value = moved
	value_changed.emit(value)


func _ink(role: StringName) -> Color:
	return UiThemeConfig.ink_in(self, role)


func _grip_knob(is_held: bool) -> void:
	if _gripping:
		_gripping.kill()
	var grip: float = 1.0 if is_held else 0.0
	var time: float = UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_FAST)
	if time <= 0.0:
		_show_grip(grip)
		return
	_gripping = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_gripping.tween_method(_show_grip, _grip, grip, time)


func _show_grip(grip: float) -> void:
	_grip = grip
	queue_redraw()


func _on_press_drag_started(drag: DragData) -> void:
	_value_before = value
	_grip_knob(true)
	drag_started.emit()
	_move_to(drag.position)


func _on_press_drag_moved(drag: DragData) -> void:
	_move_to(drag.position)


func _on_press_drag_ended(_drag: DragData) -> void:
	_grip_knob(false)
	drag_ended.emit(true)


func _on_press_drag_cancelled(_drag: DragData) -> void:
	value = _value_before
	_grip_knob(false)
	drag_ended.emit(false)
