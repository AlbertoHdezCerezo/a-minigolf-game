class_name ShotHudPart
extends MeshInstance3D
## One shape of the shot HUD: a flat quad whose shader draws it. The ShotHud gives every part
## the look, the layout of the aim and its fade; a part places itself and animates as the
## shot arms and disarms. SHOT-04, SHOT-05, SHOT-06, SHOT-07, SHOT-08, ARC-13.

const COLOR: StringName = &"color"
const OPACITY: StringName = &"opacity"
const ARMED: StringName = &"armed"
const SIZE: StringName = &"size"
const IS_OVER_EVERYTHING: StringName = &"is_over_everything"
## A quad is never thinner than this: a scale of zero has no inverse.
const MIN_SIZE: float = 0.0001

## A shadow copy: the same shape drawn dark on the ground, in place of a cast shadow.
@export var is_shadow: bool = false

var _config: ShotHudConfig
var _is_armed: bool = false
## 0 faint, 1 solid: what the shader's `armed` is now.
var _armed_amount: float = 0.0
var _armed_tween: Tween

@onready var _material: ShaderMaterial = material_override


func _ready() -> void:
	_set_armed(0.0)


## Applies the look: colour, whether a shadow copy shows, and what the part reads from
## [param config] (DBG-01).
func apply(config: ShotHudConfig) -> void:
	_config = config
	var part_color: Color = config.shadow_color if is_shadow else config.color
	_material.set_shader_parameter(COLOR, part_color)
	_material.set_shader_parameter(IS_OVER_EVERYTHING, not is_shadow)
	visible = config.casts_shadows or not is_shadow
	_apply_look(config)


## Places and sizes the part for [param layout], and animates it when the shot arms or
## disarms.
func show_aim(layout: ShotHudLayout) -> void:
	_place(layout)
	if layout.is_armed != _is_armed:
		_is_armed = layout.is_armed
		_arm(layout)


## Back to the look of a shot not armed, at once: a new aim starts.
func reset() -> void:
	_is_armed = false
	if _armed_tween != null:
		_armed_tween.kill()
	_set_armed(0.0)


## The HUD's fade: 0 hides the part, 1 shows it.
func set_opacity(opacity: float) -> void:
	var share: float = _config.shadow_opacity if is_shadow and _config != null else 1.0
	_material.set_shader_parameter(OPACITY, opacity * share)


## Whether the part dives into the ball on a release, staying solid while the others fade
## (SHOT-08). For the part to override.
func dives() -> bool:
	return false


## Sets what the part's shader reads from [param _config]. For the part to override.
func _apply_look(_config_to_apply: ShotHudConfig) -> void:
	pass


## Places and sizes the part's quad for [param _layout]. For the part to override.
func _place(_layout: ShotHudLayout) -> void:
	pass


## The shot armed or disarmed: blends between faint and solid. A part overrides it to animate
## in its own way.
func _arm(_layout: ShotHudLayout) -> void:
	_blend_armed_to(1.0 if _is_armed else 0.0, _config.arm_blend_time)


## Lays the quad flat with its centre at [param centre] on the HUD's plane, [param size]
## metres along its local X and Z, its local X turned by [param yaw].
func _place_quad(centre: Vector2, size: Vector2, yaw: float) -> void:
	size = size.max(Vector2(MIN_SIZE, MIN_SIZE))
	position = Vector3(centre.x, 0.0, centre.y)
	rotation.y = yaw
	scale = Vector3(size.x, 1.0, size.y)
	_material.set_shader_parameter(SIZE, size)


func _blend_armed_to(target: float, time: float) -> void:
	if _armed_tween != null:
		_armed_tween.kill()
	if time <= 0.0:
		_set_armed(target)
		return
	_armed_tween = create_tween()
	_armed_tween.tween_method(_set_armed, _armed_amount, target, time)


func _set_armed(amount: float) -> void:
	_armed_amount = amount
	_material.set_shader_parameter(ARMED, amount)
