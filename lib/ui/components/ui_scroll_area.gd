class_name UiScrollArea
extends ScrollContainer
## A box whose content scrolls, up and down or sideways, with a thin bar in the quiet ink.
## A finger scrolls it through the DragInputRouter: a drag that starts on it and moves
## past a small distance along its way scrolls it, and calls off the press under way on
## what is inside it. A control that keeps its drags, as a slider does, is left alone. It
## takes the wheel even at an end, so what is behind it does not zoom or pan. Its scene
## holds a disabled DraggableControl named Wiring, which is given the router. ARC-21,
## ARC-11.

## The group of the Draggables whose drags it leaves alone: a slider, a row put in order.
const KEEPS_DRAG: StringName = &"ui_keeps_drag"
## Farther than any finger travels, so the engine's own touch scrolling never starts and
## the router's is the only one.
const NO_ENGINE_TOUCH_SCROLL: int = 1 << 30
const WHEELS: Array[MouseButton] = [
	MOUSE_BUTTON_WHEEL_UP,
	MOUSE_BUTTON_WHEEL_DOWN,
	MOUSE_BUTTON_WHEEL_LEFT,
	MOUSE_BUTTON_WHEEL_RIGHT,
]

## Whether it scrolls sideways instead of up and down.
@export var is_sideways: bool = false:
	set(value):
		is_sideways = value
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
var _router: DragInputRouter
## Whether the drag under way started on it and may still scroll it.
var _can_scroll: bool = false
var _is_scrolling: bool = false

@onready var _wiring: DraggableControl = %Wiring


func _init() -> void:
	# It passes the pointer's events on, so the router still gets the presses inside it.
	mouse_filter = MOUSE_FILTER_PASS
	scroll_deadzone = NO_ENGINE_TOUCH_SCROLL


func _ready() -> void:
	_wiring.router_changed.connect(_follow_router)
	_follow_router()
	_show()


func _exit_tree() -> void:
	_listen_to_router(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_show()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index in WHEELS:
		accept_event()


func _show() -> void:
	if not is_node_ready():
		return
	horizontal_scroll_mode = SCROLL_MODE_AUTO if is_sideways else SCROLL_MODE_DISABLED
	vertical_scroll_mode = SCROLL_MODE_DISABLED if is_sideways else SCROLL_MODE_AUTO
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


## Follows every drag of the router its Wiring has now.
func _follow_router() -> void:
	_listen_to_router(false)
	_router = _wiring.router
	_listen_to_router(true)


func _listen_to_router(is_on: bool) -> void:
	if _router == null:
		return
	var handlers: Dictionary[Signal, Callable] = {
		_router.drag_started: _on_router_drag_started,
		_router.drag_moved: _on_router_drag_moved,
	}
	for event: Signal in handlers:
		if is_on and not event.is_connected(handlers[event]):
			event.connect(handlers[event])
		elif not is_on and event.is_connected(handlers[event]):
			event.disconnect(handlers[event])


## Returns how far [param movement] goes along the way it scrolls.
func _along(movement: Vector2) -> float:
	return movement.x if is_sideways else movement.y


func _scroll_by(distance: float) -> void:
	if is_sideways:
		scroll_horizontal -= roundi(distance)
	else:
		scroll_vertical -= roundi(distance)


func _on_router_drag_started(drag: DragData) -> void:
	var on_screen: Rect2 = get_global_transform_with_canvas() * Rect2(Vector2.ZERO, size)
	_is_scrolling = false
	_can_scroll = is_visible_in_tree() and on_screen.has_point(drag.start_position)


func _on_router_drag_moved(drag: DragData) -> void:
	if _is_scrolling:
		_scroll_by(_along(drag.delta))
		return
	var travelled: float = _along(drag.position - drag.start_position)
	if not _can_scroll or absf(travelled) < drag_distance:
		return
	var taker: Draggable = drag.taker
	if taker != null and (taker.is_in_group(KEEPS_DRAG) or not is_ancestor_of(taker)):
		# A slider keeps its drag, and so does what lies over it, as a window does.
		_can_scroll = false
		return
	if taker != null:
		# Off and on again: it gives the drag up, so the press under way is called off.
		taker.enabled = false
		taker.enabled = true
	_is_scrolling = true
	_scroll_by(travelled)
