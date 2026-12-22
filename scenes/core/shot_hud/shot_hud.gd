class_name ShotHud
extends Node3D
## The aiming HUD around the ball: cancel circle, drag dot and dashed line, direction arrow and
## power arc, flat in a horizontal plane through the ball's centre. It places its parts and
## fades them; each part draws and animates itself. A press shows nothing until the pull is
## long enough to be one, and the HUD fades out where the shot was taken. It plays a sound when
## it shows and each time the pull crosses the cancel circle. A shadow copy of each part can be
## drawn flat on the ground where the sun would throw it. SHOT-04, SHOT-05, SHOT-06, SHOT-07,
## ARC-13.

## The look of every part, applied again whenever it changes (DBG-01).
@export var config: ShotHudConfig
## The shot being aimed: its config gives the cancel distance the circle marks. Set by the
## level.
@export var shot: ShotController
## Where the sun shines from: the shadow is shifted along it. Without one the shadow lies
## right under the HUD. Set by the level.
@export var sun: Node3D

var _layout := ShotHudLayout.new()
var _parts: Array[ShotHudPart] = []
var _is_shown: bool = false
var _is_armed: bool = false
var _opacity: float = 0.0
var _fade: Tween

@onready var _shadows: Node3D = %Shadows
@onready var _show_sound: AudioStreamPlayer = %ShowSound
@onready var _arm_sound: AudioStreamPlayer = %ArmSound
@onready var _disarm_sound: AudioStreamPlayer = %DisarmSound


func _ready() -> void:
	if config == null or shot == null:
		push_error("%s needs a config and a shot." % get_path())
		return
	# Placed from input, not in the physics step: interpolation would trail the finger by a tick.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for child: Node in get_children() + _shadows.get_children():
		if child is ShotHudPart:
			var part: ShotHudPart = child
			_parts.append(part)
	shot.aim_started.connect(_on_shot_aim_started)
	shot.aim_changed.connect(_on_shot_aim_changed)
	shot.aim_cancelled.connect(_on_shot_aim_cancelled)
	shot.shot_fired.connect(_on_shot_shot_fired)
	config.changed.connect(_apply_look)
	_apply_look()
	_set_opacity(0.0)


func _on_shot_aim_started(_aim: AimData) -> void:
	# Nothing shows until the pull is long enough: a tap never flashes the HUD.
	_is_shown = false
	_fade_to(0.0, 0.0)
	for part: ShotHudPart in _parts:
		part.reset()


func _on_shot_aim_changed(aim: AimData) -> void:
	if not _is_shown and aim.pull.length() < config.show_distance:
		return  # too short to be a pull yet: a click shows and plays nothing
	_draw_aim(aim)
	if not _is_shown:
		_is_shown = true
		_is_armed = _layout.is_armed
		_fade_to(1.0, config.fade_in_time)
		_show_sound.play()
	elif _layout.is_armed != _is_armed:
		_is_armed = _layout.is_armed
		if _is_armed:
			_arm_sound.play()
		else:
			_disarm_sound.play()


func _on_shot_aim_cancelled() -> void:
	_fade_to(0.0, config.fade_out_time)


func _on_shot_shot_fired(_aim: AimData) -> void:
	_fade_to(0.0, config.fade_out_time)


func _apply_look() -> void:
	for sound: AudioStreamPlayer in [_show_sound, _arm_sound, _disarm_sound]:
		sound.volume_db = config.sound_volume_db
	for part: ShotHudPart in _parts:
		part.apply(config)
		if _is_shown:
			part.show_aim(_layout)  # sizes changed: place the part again


func _draw_aim(aim: AimData) -> void:
	global_position = aim.ball_position + Vector3.UP * config.height_offset
	_shadows.position = _shadow_offset()
	_layout.update(aim, shot.config, config)
	for part: ShotHudPart in _parts:
		part.show_aim(_layout)


## From the HUD to its shadow: down to the ground, and along the sun's rays.
func _shadow_offset() -> Vector3:
	var down: Vector3 = Vector3.DOWN * config.shadow_drop
	if sun == null:
		return down
	var ray: Vector3 = -sun.global_basis.z
	if ray.y >= 0.0:
		return down  # the sun is at or under the horizon: no shadow to throw
	return ray * (config.shadow_drop / -ray.y)


func _fade_to(opacity: float, time: float) -> void:
	if _fade != null:
		_fade.kill()
	if time <= 0.0:
		_set_opacity(opacity)
		return
	_fade = create_tween()
	_fade.tween_method(_set_opacity, _opacity, opacity, time)


func _set_opacity(opacity: float) -> void:
	_opacity = opacity
	visible = opacity > 0.0
	for part: ShotHudPart in _parts:
		part.set_opacity(opacity)
