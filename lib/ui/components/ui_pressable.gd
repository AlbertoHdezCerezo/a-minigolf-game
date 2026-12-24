class_name UiPressable
extends UiPanel
## A panel a finger or the pointer presses: the base of the buttons, the rows and the
## thumbnails. Pressed through its DraggableControl, which whoever wires the UI gives a
## router (ARC-11): it says pressed when the finger lifts still on it. Under the pointer or
## a finger it lights up: its border and content ease to the solid ink and it fills with
## the theme's hover colour. On, it is filled with the ink and written in the inverse ink.
## Disabled, it is faint and takes no press. Its scene holds the DraggableControl, named
## Press. ARC-21, ARC-11, PLAT-11.

## The finger lifted on it. A toggle has already changed.
signal pressed
## The pointer came over it, or left.
signal hovered(is_hovered: bool)
## A finger went down on it, or is no longer down.
signal held(is_held: bool)

## What it looks like at rest.
enum Kind {
	## An outline with its surface's background.
	OUTLINE,
	## Filled with the ink, for the one action that matters most.
	INK,
	## No outline and no background.
	BARE,
	## Filled with the danger colour, for what cannot be undone.
	DANGER,
	## An outline over a fill of the inverse ink, for what sits over anything: an option of
	## a menu.
	SURFACE,
}

## What it looks like at rest.
@export var kind: Kind = Kind.OUTLINE:
	set(value):
		kind = value
		_show()
## Whether a press turns it on, and the next one off.
@export var is_toggle: bool = false
## Whether it is on: filled with the ink.
@export var is_on: bool = false:
	set(value):
		is_on = value
		_show()
## Whether it is faint and takes no press.
@export var is_disabled: bool = false:
	set(value):
		is_disabled = value
		if is_node_ready():
			_press.enabled = not is_disabled
			_show()
## What it does, in a few words, for a tip.
@export var hint: String = ""
## The key that does the same, for a tip.
@export var hint_key: String = ""
## How small it is while a finger is down on it, as a share of its size: it springs back
## when the finger lifts. 1 is no change.
@export_range(0.8, 1.0, 0.01) var held_scale: float = 0.95
## The size of a fingertip, for its DraggableControl.
@export var input_config: InputConfig:
	set(value):
		input_config = value
		if is_node_ready():
			_press.input_config = input_config

## The router its presses come from. Whoever wires the UI gives it, to this or to every
## Draggable under a root; a component that makes pressables later passes its own on.
var router: DragInputRouter:
	get:
		return _given_router if _press == null else _press.router
	set(value):
		_given_router = value
		if _press != null:
			_press.router = value

## Which presses it wins: a higher one takes the press from what is under it. Its
## DraggableControl's own, until it is set.
var press_priority: int:
	get:
		return _own_priority if _has_own_priority or _press == null else _press.priority
	set(value):
		_own_priority = value
		_has_own_priority = true
		if _press != null:
			_press.priority = value

## The router it was given before its DraggableControl was there to take it.
var _given_router: DragInputRouter
var _own_priority: int = 0
var _has_own_priority: bool = false
var _is_hovered: bool = false
var _is_pressed: bool = false
## How lit it is: 0 at rest, 1 under the pointer or a finger.
var _light: float = 0.0
var _lighting: Tween
var _squeezing: Tween

@onready var _press: DraggableControl = %Press


func _init() -> void:
	super()
	# It passes the pointer's events on, so the router still gets the press.
	mouse_filter = MOUSE_FILTER_PASS


func _ready() -> void:
	super()
	if input_config != null:
		_press.input_config = input_config
	_press.enabled = not is_disabled
	if _given_router != null:
		_press.router = _given_router
	if _has_own_priority:
		_press.priority = _own_priority
	_press.drag_started.connect(_on_press_drag_started)
	_press.drag_ended.connect(_on_press_drag_ended)
	_press.drag_cancelled.connect(_on_press_drag_cancelled)
	mouse_entered.connect(_on_hovered.bind(true))
	mouse_exited.connect(_on_hovered.bind(false))
	_show_light(0.0)


## Whether the pointer or a finger is on it.
func is_lit() -> bool:
	return _is_hovered or _is_pressed


## Whether it is filled: on, or of a kind that is filled at rest.
func is_filled() -> bool:
	return is_on or kind == Kind.INK or kind == Kind.DANGER


## Returns the colour of what is written or drawn on it, the way it is now. At rest that is
## the ink named [param rest], one of the INK names.
func get_content_color(rest: StringName = UiThemeConfig.INK_MAIN) -> Color:
	if is_filled():
		return _ink(UiThemeConfig.INK_INVERSE)
	if is_disabled:
		return _ink(UiThemeConfig.INK_FAINT)
	return _ink(rest).lerp(_ink(UiThemeConfig.INK_MAIN), _light)


func _border_color() -> Color:
	if is_filled():
		return _background_color()
	if kind == Kind.BARE:
		return Color(_ink(UiThemeConfig.INK_MAIN), 0.0)
	if is_disabled:
		return _ink(UiThemeConfig.INK_FAINT)
	return super().lerp(_ink(UiThemeConfig.INK_MAIN), _light)


func _background_color() -> Color:
	var hover: Color = _ink(UiThemeConfig.INK_HOVER)
	if is_filled():
		var fill: Color = _ink(
			UiThemeConfig.INK_DANGER if kind == Kind.DANGER else UiThemeConfig.INK_MAIN
		)
		if is_disabled:
			return _ink(UiThemeConfig.INK_FAINT)
		return fill.lerp(_ink(UiThemeConfig.INK_INVERSE), hover.a * _light)
	var rest: Color = super()
	match kind:
		Kind.BARE:
			rest = Color(hover, 0.0)
		Kind.SURFACE:
			rest = _ink(UiThemeConfig.INK_INVERSE)
		_:
			pass
	return rest.blend(Color(hover, hover.a * _light))


## Returns the colour named [param role], one of the INK names.
func _ink(role: StringName) -> Color:
	return UiThemeConfig.ink_in(self, role)


## Whether a finger that lifts on it now presses it. A component that does something else
## with a drag says no.
func _counts_as_press() -> bool:
	return true


func _on_hovered(is_hovered: bool) -> void:
	_is_hovered = is_hovered
	_light_up()
	hovered.emit(is_hovered)


func _on_press_drag_started(_drag: DragData) -> void:
	_is_pressed = true
	_light_up()
	_squeeze(true)
	held.emit(true)


func _on_press_drag_cancelled(_drag: DragData) -> void:
	_is_pressed = false
	_light_up()
	_squeeze(false)
	held.emit(false)


func _on_press_drag_ended(drag: DragData) -> void:
	_is_pressed = false
	_light_up()
	_squeeze(false)
	held.emit(false)
	# A finger that slid off it before lifting changed its mind.
	if not _press.is_over(drag.position) or not _counts_as_press():
		return
	if is_toggle:
		is_on = not is_on
	pressed.emit()


## Lights it up under the pointer or a finger, or lets it rest, from wherever it was left.
func _light_up() -> void:
	if _lighting:
		_lighting.kill()
	var light: float = 1.0 if (_is_hovered or _is_pressed) and not is_disabled else 0.0
	var time: float = UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_FAST)
	if time <= 0.0:
		_show_light(light)
		return
	_lighting = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lighting.tween_method(_show_light, _light, light, time)


## Makes it a little smaller under a finger, or lets it spring back to its size. With less
## motion it keeps its size.
func _squeeze(is_held: bool) -> void:
	if _squeezing:
		_squeezing.kill()
	var time: float = UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_FAST)
	if time <= 0.0 or is_disabled:
		scale = Vector2.ONE
		return
	pivot_offset = size / 2.0
	_squeezing = create_tween()
	if is_held:
		_squeezing.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_squeezing.tween_property(self, ^"scale", Vector2.ONE * held_scale, time / 2.0)
	else:
		_squeezing.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_squeezing.tween_property(self, ^"scale", Vector2.ONE, time * 1.5)


## Shows it [param light] of its way from rest, 0, to lit, 1.
func _show_light(light: float) -> void:
	_light = light
	_show()
