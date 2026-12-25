class_name UiScrollArea
extends ScrollContainer
## A box whose content scrolls, up and down or sideways, with a thin bar in the quiet ink.
## A finger scrolls it, with nothing to wire: a drag that starts on it or on what is
## inside it and moves past a small distance along its way scrolls it, and calls off the
## press under way on what is inside it. A control that keeps its finger, as a slider
## does, is left alone. The wheel scrolls it along its way, and it takes the wheel even at
## an end, so what is behind it does not zoom or pan. ARC-21, ARC-11.

## Farther than any finger travels, so the engine's own touch scrolling never starts and
## its own is the only one.
const NO_ENGINE_TOUCH_SCROLL: int = 1 << 30
const WHEELS: Array[MouseButton] = [
	MOUSE_BUTTON_WHEEL_UP,
	MOUSE_BUTTON_WHEEL_DOWN,
	MOUSE_BUTTON_WHEEL_LEFT,
	MOUSE_BUTTON_WHEEL_RIGHT,
]

## How far one step of the wheel scrolls it.
const WHEEL_STEP: float = 40.0

## Whether it scrolls sideways instead of up and down.
@export var is_sideways: bool = false:
	set(value):
		is_sideways = value
		_show()
## Whether it shows its bar. Without it, what is cut off at its edge says there is more.
@export var has_bar: bool = true:
	set(value):
		has_bar = value
		_show()
## How wide its bar is.
@export_range(2, 16, 1, "suffix:px") var bar_width: int = 6:
	set(value):
		bar_width = value
		_show()
## How far a finger moves along its way before the drag scrolls it: less is still a press.
@export_range(0.0, 64.0, 1.0, "suffix:px") var drag_distance: float = 8.0

var _grabber: StyleBoxFlat = StyleBoxFlat.new()
var _track: StyleBoxFlat = StyleBoxFlat.new()
## The finger on it, or the one it took from what is inside it.
var _press: UiPress = UiPress.new()
## The fingers on what is inside it, which may still turn into a scroll.
var _watched: Array[UiPress] = []
var _is_scrolling: bool = false
## Where the finger that scrolls it last was.
var _last_at: Vector2 = Vector2.ZERO


func _init() -> void:
	mouse_filter = MOUSE_FILTER_PASS
	scroll_deadzone = NO_ENGINE_TOUCH_SCROLL
	add_child(_press, false, INTERNAL_MODE_BACK)


func _ready() -> void:
	_press.went_down.connect(_on_press_went_down)
	_press.moved.connect(_on_press_moved.bind(_press))
	_press.lifted.connect(_on_press_stopped.unbind(1))
	_press.called_off.connect(_on_press_stopped)
	_show()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_show()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or click.button_index not in WHEELS:
		return
	accept_event()
	if not click.pressed:
		return
	var back: bool = click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]
	var step: int = roundi(WHEEL_STEP * maxf(click.factor, 1.0) * (-1.0 if back else 1.0))
	if is_sideways:
		scroll_horizontal += step
	else:
		scroll_vertical += step


func _show() -> void:
	if not is_node_ready():
		return
	var along: ScrollMode = SCROLL_MODE_AUTO if has_bar else SCROLL_MODE_SHOW_NEVER
	horizontal_scroll_mode = along if is_sideways else SCROLL_MODE_DISABLED
	vertical_scroll_mode = SCROLL_MODE_DISABLED if is_sideways else along
	_grabber.bg_color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_QUIET)
	_grabber.set_corner_radius_all(bar_width)
	_track.bg_color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_FAINT)
	_track.set_corner_radius_all(bar_width)
	_track.set_content_margin_all(bar_width / 2.0)
	for bar: ScrollBar in [get_h_scroll_bar(), get_v_scroll_bar()]:
		bar.begin_bulk_theme_override()
		bar.add_theme_stylebox_override(&"scroll", _track)
		bar.add_theme_stylebox_override(&"scroll_focus", _track)
		for state: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
			bar.add_theme_stylebox_override(state, _grabber)
		bar.end_bulk_theme_override()


## Follows [param finger], which pressed something inside it: if it moves far enough
## along its way before it lifts, it scrolls instead, unless that finger is kept.
func watch(press: UiPress) -> void:
	if press == _press or press in _watched or not is_visible_in_tree():
		return
	_watched.append(press)
	press.moved.connect(_on_press_moved.bind(press))
	press.lifted.connect(_forget.bind(press).unbind(1))
	press.called_off.connect(_forget.bind(press))


func _forget(press: UiPress) -> void:
	if press not in _watched:
		return
	_watched.erase(press)
	press.moved.disconnect(_on_press_moved)
	press.lifted.disconnect(_forget)
	press.called_off.disconnect(_forget)


## Returns how far [param movement] goes along the way it scrolls.
func _along(movement: Vector2) -> float:
	return movement.x if is_sideways else movement.y


func _scroll_by(distance: float) -> void:
	if is_sideways:
		scroll_horizontal -= roundi(distance)
	else:
		scroll_vertical -= roundi(distance)


func _on_press_went_down(at: Vector2) -> void:
	_is_scrolling = false
	_last_at = at


func _on_press_stopped() -> void:
	_is_scrolling = false


func _on_press_moved(at: Vector2, press: UiPress) -> void:
	if _is_scrolling:
		if press == _press:
			_scroll_by(_along(at - _last_at))
			_last_at = at
		return
	var travelled: float = _along(at - press.get_start())
	if absf(travelled) < drag_distance:
		return
	if press.keeps_finger:
		# A slider keeps its drag.
		_forget(press)
		return
	if press != _press and _press.is_down():
		# Its own finger is already down: one finger scrolls it at a time.
		_forget(press)
		return
	if press != _press:
		# It takes the finger: the press under way inside it is called off.
		var index: int = press.get_finger()
		press.call_off()
		_press.follow(index, at)
	_is_scrolling = true
	_last_at = at
	_scroll_by(travelled)
