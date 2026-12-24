class_name UiSwitch
extends UiPressable
## On or off, for a setting that holds: show the grid, keep the edges. Off, it is an outline
## with its knob at the left; on, it is filled with the ink and its knob is at the right.
## The knob slides and stretches on its way while the fill follows it from the left, and it
## widens under a finger; it jumps when the player asks for less motion. A setting given
## from code is shown and says nothing. ARC-21, ARC-11, PLAT-11.

## The player turned it on or off.
signal toggled(is_on: bool)

## How wide it is, as a share of its height.
@export_range(1.0, 3.0, 0.05) var width_share: float = 1.75:
	set(value):
		width_share = value
		_show()
## The space between its knob and its outline.
@export_range(0.0, 12.0, 0.5, "suffix:px") var knob_inset: float = 4.0:
	set(value):
		knob_inset = value
		queue_redraw()

## How much wider than round its knob is half way along, as a share of its width.
@export_range(0.0, 1.0, 0.05) var slide_stretch: float = 0.35
## How far along its way its knob has turned to the inverse ink.
@export_range(0.05, 1.0, 0.05) var knob_turn: float = 0.35
## How much wider its knob is under a finger, as a share of its width.
@export_range(0.0, 1.0, 0.05) var held_stretch: float = 0.3

## Where its knob is: 0 at the left, 1 at the right.
var _slide: float = 0.0
## Where its knob is going.
var _slide_goal: float = 0.0
var _sliding: Tween
## How far its knob has widened under a finger: 0 at rest, 1 held.
var _grip: float = 0.0
var _gripping: Tween
var _knob: StyleBoxFlat = StyleBoxFlat.new()
var _fill: StyleBoxFlat = StyleBoxFlat.new()


func _ready() -> void:
	super()
	_slide = 1.0 if is_on else 0.0
	_slide_goal = _slide
	_knob.anti_aliasing = true
	_fill.anti_aliasing = true
	pressed.connect(_on_pressed)
	held.connect(_on_held)


func _draw() -> void:
	super()
	var fill: Rect2 = get_fill_rect()
	if fill.size.x > 0.0:
		_fill.bg_color = _ink(UiThemeConfig.INK_FAINT if is_disabled else UiThemeConfig.INK_MAIN)
		_fill.set_corner_radius_all(ceili(size.y / 2.0))
		draw_style_box(_fill, fill)
	_knob.bg_color = get_content_color()
	_knob.set_corner_radius_all(ceili(size.y / 2.0))
	draw_style_box(_knob, get_knob_rect())


## Returns where its knob is drawn, in its own pixels: round at rest, wider on its way
## across and under a finger, and never past the side it rests on.
func get_knob_rect() -> Rect2:
	var side: float = size.y - knob_inset * 2.0
	var stretch: float = sin(_slide * PI) * slide_stretch + _grip * held_stretch
	var width: float = side * (1.0 + stretch)
	var room: float = size.x - knob_inset * 2.0 - width
	return Rect2(knob_inset + room * _slide, knob_inset, width, side)


## Returns where its fill of the ink is drawn, in its own pixels: none while it is off,
## all of it while it is on, and on the way from its left edge to just past its knob, so
## the knob is always on it.
func get_fill_rect() -> Rect2:
	if _slide <= 0.0:
		return Rect2()
	return Rect2(0.0, 0.0, get_knob_rect().end.x + knob_inset, size.y)


## Returns the colour of its knob: the ink off, and the inverse ink as soon as it is on
## its fill.
func get_content_color(rest: StringName = UiThemeConfig.INK_MAIN) -> Color:
	var off: Color = _ink(UiThemeConfig.INK_FAINT if is_disabled else rest)
	return off.lerp(_ink(UiThemeConfig.INK_INVERSE), smoothstep(0.0, knob_turn, _slide))


## The fill is drawn over it, so its own background stays that of a switch that is off.
func _background_color() -> Color:
	var hover: Color = _ink(UiThemeConfig.INK_HOVER)
	return Color(hover, hover.a * _light)


func _border_color() -> Color:
	return _ink(UiThemeConfig.INK_FAINT if is_disabled else UiThemeConfig.INK_MAIN)


func _show() -> void:
	super()
	if not is_node_ready():
		return
	var height: float = UiThemeConfig.control_height_in(self, UiScalesConfig.ControlSize.SM)
	custom_minimum_size = Vector2(roundf(height * width_share), height)
	_slide_knob()


## Slides the knob to the side it belongs on, from wherever it is.
func _slide_knob() -> void:
	var slide: float = 1.0 if is_on else 0.0
	if is_equal_approx(slide, _slide_goal):
		return
	_slide_goal = slide
	if _sliding:
		_sliding.kill()
	var time: float = UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_NORMAL)
	if time <= 0.0:
		_show_slide(slide)
		return
	_sliding = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_sliding.tween_method(_show_slide, _slide, slide, time)


## Shows its knob [param slide] of its way across, with as much of its fill.
func _show_slide(slide: float) -> void:
	_slide = slide
	# The panel's own show, not this one, which would start the slide again.
	super._show()


func _show_grip(grip: float) -> void:
	_grip = grip
	queue_redraw()


func _on_held(is_held: bool) -> void:
	if _gripping:
		_gripping.kill()
	var grip: float = 1.0 if is_held else 0.0
	var time: float = UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_FAST)
	if time <= 0.0:
		_show_grip(grip)
		return
	_gripping = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_gripping.tween_method(_show_grip, _grip, grip, time)


func _on_pressed() -> void:
	toggled.emit(is_on)
