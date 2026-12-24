class_name UiIconButton
extends UiPanel
## A round button with an icon, drawn as a panel is. Pressed with a finger or the mouse through its
## DraggableControl, which whoever wires the UI gives a router (ARC-11): it says pressed when
## the finger lifts still on it. At rest its icon is in the quiet ink; under the pointer or a
## finger the icon and the border ease to the solid ink. It can turn its icon into another one.
## ARC-21, ARC-11, PLAT-11.

## The finger lifted on the button.
signal pressed

## How far an icon turns as another takes its place.
const QUARTER_TURN: float = PI / 2.0

## The icon it shows, put there at once: [method show_icon] turns it into another.
@export var icon: Texture2D:
	set(value):
		icon = value
		if is_node_ready():
			show_icon(icon, false)
## The size of a fingertip, for its DraggableControl.
@export var input_config: InputConfig:
	set(value):
		input_config = value
		if is_node_ready():
			_press.input_config = input_config

var _is_hovered: bool = false
var _is_pressed: bool = false
## How lit it is: 0 at rest, 1 under the pointer or a finger.
var _light: float = 0.0
var _lighting: Tween
## How far the next icon has taken the place of the current one: 0 not at all, 1 fully.
var _turn: float = 0.0
var _turning: Tween

@onready var _icon: TextureRect = %Icon
@onready var _next_icon: TextureRect = %NextIcon
@onready var _press: DraggableControl = %Press


func _init() -> void:
	super()
	# The button passes the pointer's events on, so the router still gets the press.
	mouse_filter = MOUSE_FILTER_PASS


func _ready() -> void:
	super()
	_icon.texture = icon
	_press.input_config = input_config
	_press.drag_started.connect(_on_press_drag_started)
	_press.drag_ended.connect(_on_press_drag_ended)
	_press.drag_cancelled.connect(_on_press_drag_cancelled)
	mouse_entered.connect(_on_hovered.bind(true))
	mouse_exited.connect(_on_hovered.bind(false))
	_icon.resized.connect(_centre_pivots)
	_centre_pivots()
	_show_turn(0.0)
	_show_light(0.0)


## Shows [param texture] in place of the icon it shows: the one turns into the other, or at
## once when [param is_animated] is off or the player asks for less motion. Asked again on
## its way, it goes on from where it is.
func show_icon(texture: Texture2D, is_animated: bool = true) -> void:
	var turn: float = 0.0
	if texture != _icon.texture:
		if texture != _next_icon.texture and _turn > 0.0:
			# A third icon asked for on the way: the turn under way is taken as done.
			_icon.texture = _next_icon.texture
			_turn = 0.0
		_next_icon.texture = texture
		turn = 1.0
	if _turning:
		_turning.kill()
	var time: float = UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_NORMAL)
	if not is_animated or time <= 0.0:
		_show_turn(turn)
		_settle_turn()
		return
	_turning = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_turning.tween_method(_show_turn, _turn, turn, time * absf(turn - _turn))
	_turning.tween_callback(_settle_turn)


func _border_color() -> Color:
	return super().lerp(_ink(UiThemeConfig.INK_MAIN), _light)


func _show() -> void:
	super()
	if not is_node_ready():
		return
	var ink: Color = _ink(UiThemeConfig.INK_QUIET).lerp(_ink(UiThemeConfig.INK_MAIN), _light)
	_icon.self_modulate = ink
	_next_icon.self_modulate = ink


func _ink(role: StringName) -> Color:
	return get_theme_color(role, UiThemeConfig.INK)


func _on_hovered(is_hovered: bool) -> void:
	_is_hovered = is_hovered
	_light_up()


func _on_press_drag_started(_drag: DragData) -> void:
	_is_pressed = true
	_light_up()


func _on_press_drag_cancelled(_drag: DragData) -> void:
	_is_pressed = false
	_light_up()


func _on_press_drag_ended(drag: DragData) -> void:
	_is_pressed = false
	_light_up()
	# A finger that slid off the button before lifting changed its mind.
	if _press.is_over(drag.position):
		pressed.emit()


## Lights the button up under the pointer or a finger, or lets it rest, from wherever it was
## left.
func _light_up() -> void:
	if _lighting:
		_lighting.kill()
	var light: float = 1.0 if _is_hovered or _is_pressed else 0.0
	var time: float = UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_FAST)
	if time <= 0.0:
		_show_light(light)
		return
	_lighting = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lighting.tween_method(_show_light, _light, light, time)


## Shows the button [param light] of its way from rest, 0, to lit, 1: its icon goes from
## the quiet ink to the solid one, and its border from its surface's to the solid ink.
func _show_light(light: float) -> void:
	_light = light
	_show()


## Shows the next icon [param turn] of its way into the place of the current one.
func _show_turn(turn: float) -> void:
	_turn = turn
	_icon.modulate.a = 1.0 - turn
	_icon.rotation = turn * QUARTER_TURN
	_next_icon.modulate.a = turn
	_next_icon.rotation = (turn - 1.0) * QUARTER_TURN


## The turn is over: the next icon is now the one it shows.
func _settle_turn() -> void:
	if _turn >= 1.0:
		_icon.texture = _next_icon.texture
		_show_turn(0.0)
	if _turn <= 0.0:
		_next_icon.texture = null


func _centre_pivots() -> void:
	_icon.pivot_offset = _icon.size / 2.0
	_next_icon.pivot_offset = _next_icon.size / 2.0
