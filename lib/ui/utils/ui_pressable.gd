class_name UiPressable
extends UiPanel
## A panel a finger or the pointer presses: the base of the buttons, the rows and the
## thumbnails. It answers to a press by itself, with nothing to wire: it says pressed when
## the finger lifts still on it, and the press stops there (ARC-11). It can be given an
## area to press no smaller than a fingertip (PLAT-11). Under the pointer it lights up: its
## border and content ease to the solid ink and it fills with the theme's hover colour.
## Under a finger it fills with the ink. On, it is filled with the ink and written in the
## inverse ink. Disabled, it is faint and takes no press. One that sits on another that
## fills is told how much, and trades its inks by as much. ARC-21, ARC-11, PLAT-11.

## The finger lifted on it. A toggle has already changed.
signal pressed
## The pointer came over it, or left.
signal hovered(is_hovered: bool)
## A finger went down on it, or is no longer down.
signal held(is_held: bool)
## How much of the ink fills it changed, as it eases under the pointer or a finger.
signal fill_changed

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
## How much of the ink fills it while a finger is down on it, and how much a fill it
## already has gives way: 0 is no change.
@export_range(0.0, 1.0, 0.05) var held_fill: float = 1.0
@export_range(0.0, 1.0, 0.05) var held_dim: float = 0.25
## How much of the ink fills it under the pointer: 0 is the theme's hover colour alone.
@export_range(0.0, 1.0, 0.05) var hover_fill: float = 0.0:
	set(value):
		hover_fill = value
		_show()
		fill_changed.emit()
## How much of the ink fills what it sits on, as a row under the pointer: its inks trade
## places by as much, so it is still seen.
@export_range(0.0, 1.0, 0.05) var on_ink: float = 0.0:
	set(value):
		on_ink = value
		_show()
## How small the area that takes its presses can be, on each side: a fingertip, where
## fingers press it. Nothing by default, for controls packed close together.
@export_range(0.0, 96.0, 1.0, "suffix:px") var min_press_size: float = 0.0

var _is_hovered: bool = false
var _is_pressed: bool = false
## How lit it is: 0 at rest, 1 under the pointer or a finger.
var _light: float = 0.0
var _lighting: Tween
var _held: float = 0.0
var _filling: Tween

var _press: UiPress = UiPress.new()


func _init() -> void:
	super()
	# It passes on what it does not take, as the wheel, to a box that scrolls.
	mouse_filter = MOUSE_FILTER_PASS
	add_child(_press, false, INTERNAL_MODE_BACK)


func _ready() -> void:
	super()
	_press.enabled = not is_disabled
	_press.went_down.connect(_on_press_went_down)
	_press.lifted.connect(_on_press_lifted)
	_press.called_off.connect(_on_press_called_off)
	mouse_entered.connect(_on_hovered.bind(true))
	mouse_exited.connect(_on_hovered.bind(false))
	_show_light(0.0)


## Takes a press a little outside it when it is smaller than a fingertip.
func _has_point(point: Vector2) -> bool:
	var missing: Vector2 = (Vector2.ONE * min_press_size - size).max(Vector2.ZERO) / 2.0
	return Rect2(-missing, size + missing * 2.0).has_point(point)


## Whether the pointer or a finger is on it.
func is_lit() -> bool:
	return _is_hovered or _is_pressed


## Whether it is filled: on, or of a kind that is filled at rest.
func is_filled() -> bool:
	return is_on or kind == Kind.INK or kind == Kind.DANGER


## Returns how much of the ink fills it now: 1 when it is filled, and as much as the
## pointer or a finger on it fills it otherwise.
func get_fill() -> float:
	if is_filled():
		return 1.0
	return maxf(hover_fill * _light, held_fill * _held)


## Returns the colour of what is written or drawn on it, the way it is now. At rest that is
## the ink named [param rest], one of the INK names.
func get_content_color(rest: StringName = UiThemeConfig.INK_MAIN) -> Color:
	if is_filled():
		return _ink(UiThemeConfig.INK_INVERSE)
	if is_disabled:
		return _ink(UiThemeConfig.INK_FAINT)
	var lit: Color = _ink(rest).lerp(_ink(UiThemeConfig.INK_MAIN), _light)
	return lit.lerp(_ink(UiThemeConfig.INK_INVERSE), get_fill())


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
		var lit: Color = fill.lerp(_ink(UiThemeConfig.INK_INVERSE), hover.a * _light)
		return lit.lerp(_ink(UiThemeConfig.INK_INVERSE), held_dim * _held)
	var rest: Color = super()
	match kind:
		Kind.BARE:
			rest = Color(hover, 0.0)
		Kind.SURFACE:
			rest = _ink(UiThemeConfig.INK_INVERSE)
		_:
			pass
	var lit: Color = rest.blend(Color(hover, hover.a * _light))
	return lit.lerp(_ink(UiThemeConfig.INK_MAIN), get_fill())


## Returns the colour named [param role], one of the INK names. On something filled with
## the ink, the ink and its inverse trade places and the others take the inverse's hue.
func _ink(role: StringName) -> Color:
	var ink: Color = UiThemeConfig.ink_in(self, role)
	if on_ink <= 0.0 or role == UiThemeConfig.INK_DANGER:
		return ink
	var other: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_INVERSE)
	if role == UiThemeConfig.INK_INVERSE:
		other = UiThemeConfig.ink_in(self, UiThemeConfig.INK_MAIN)
	elif role != UiThemeConfig.INK_MAIN:
		other.a = ink.a
	return ink.lerp(other, on_ink)


## Whether a finger that lifts on it now presses it. A component that does something else
## with a drag says no.
func _counts_as_press() -> bool:
	return true


func _on_hovered(is_hovered: bool) -> void:
	_is_hovered = is_hovered
	_light_up()
	hovered.emit(is_hovered)


func _on_press_went_down(_at: Vector2) -> void:
	_hold(true)


func _on_press_called_off() -> void:
	_hold(false)


func _on_press_lifted(at: Vector2) -> void:
	_hold(false)
	# A finger that slid off it before lifting changed its mind.
	var is_on_it: bool = _has_point(get_global_transform_with_canvas().affine_inverse() * at)
	if not is_on_it or not is_visible_in_tree() or not _counts_as_press():
		return
	if is_toggle:
		is_on = not is_on
	pressed.emit()


func _hold(is_held: bool) -> void:
	_is_pressed = is_held
	_light_up()
	_fill_up()
	held.emit(is_held)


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


## Fills it with the ink while a finger is down on it, and lets the fill go after. With
## less motion it changes at once.
func _fill_up() -> void:
	if _filling:
		_filling.kill()
	var held: float = 1.0 if _is_pressed and not is_disabled else 0.0
	var time: float = UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_FAST)
	if time <= 0.0:
		_show_held(held)
		return
	_filling = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# It fills fast, so a quick tap is seen, and lets go slower.
	_filling.tween_method(_show_held, _held, held, time / 2.0 if held > 0.0 else time * 1.5)


## Shows it [param held] of its way from not held, 0, to held, 1.
func _show_held(held: float) -> void:
	_held = held
	_show()
	fill_changed.emit()


## Shows it [param light] of its way from rest, 0, to lit, 1.
func _show_light(light: float) -> void:
	_light = light
	_show()
	fill_changed.emit()
