class_name UiSwitch
extends UiPressable
## On or off, for a setting that holds: show the grid, keep the edges. Off, it is an outline
## with its knob at the left; on, it is filled with the ink and its knob is at the right.
## The knob slides, or jumps when the player asks for less motion. A setting given from
## code is shown and says nothing. ARC-21, ARC-11, PLAT-11.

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

## Where its knob is: 0 at the left, 1 at the right.
var _slide: float = 0.0
var _sliding: Tween


func _ready() -> void:
	super()
	_slide = 1.0 if is_on else 0.0
	pressed.connect(_on_pressed)


func _draw() -> void:
	super()
	var radius: float = size.y / 2.0 - knob_inset
	var left: float = knob_inset + radius
	var right: float = size.x - knob_inset - radius
	var ink: Color = get_content_color()
	draw_circle(Vector2(lerpf(left, right, _slide), size.y / 2.0), radius, ink)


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
	if is_equal_approx(slide, _slide) and (_sliding == null or not _sliding.is_running()):
		return
	if _sliding:
		_sliding.kill()
	var time: float = UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_FAST)
	if time <= 0.0:
		_show_slide(slide)
		return
	_sliding = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sliding.tween_method(_show_slide, _slide, slide, time)


func _show_slide(slide: float) -> void:
	_slide = slide
	queue_redraw()


func _on_pressed() -> void:
	toggled.emit(is_on)
