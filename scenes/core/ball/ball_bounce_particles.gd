class_name BallBounceParticles
extends Node3D
## The burst of sparks where the ball hits a wall: a few water drops that pop out of the hit,
## fly a short way and fade as they drift on, with a quick flash under them. A harder hit makes
## a bigger burst; a hit slower than the config's minimum makes none. BALL-07, ARC-09.
##
## Each spark is a quad placed on the hit; ball_bounce_spark.gdshader draws it flat to the screen
## and runs its animation from its age, which this node counts up. A pool of BURSTS bursts takes
## the hits in turn, so a new hit cuts a burst still showing short only when it is the fourth
## within one lifetime: then it takes the oldest.

## Bursts in the pool: enough for a ball rattling in a corner.
const BURSTS: int = 3
## Sparks in one burst, at most.
const MAX_SPARKS: int = 8
## Share of the full distance a spark of the softest burst flies.
## How far, in radians, a spark may stray from its even place in the fan.
const ANGLE_JITTER: float = 0.125
const SHADER: Shader = preload("res://scenes/core/ball/ball_bounce_spark.gdshader")

## The look and feel of the bursts (DBG-01).
@export var config: BallBounceParticlesConfig

var _material: ShaderMaterial = ShaderMaterial.new()
## Per burst: its flash, then its sparks.
var _bursts: Array[Array] = []
## Per burst: seconds since it fired; below zero when it is not showing.
var _ages: PackedFloat32Array = PackedFloat32Array()
var _next: int = 0
var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	if config == null:
		config = BallBounceParticlesConfig.new()
	top_level = true
	global_transform = Transform3D.IDENTITY
	# A spark is put on its hit and never moves: interpolating it would draw a new burst between
	# the last hit and this one for a frame. Its quads take this mode from it.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material.shader = SHADER
	var quad: QuadMesh = QuadMesh.new()
	# The shader moves the quad well off the hit, and draws it towards the camera.
	quad.custom_aabb = AABB(Vector3.ONE * -0.25, Vector3.ONE * 0.5)
	for burst: int in BURSTS:
		var parts: Array[MeshInstance3D] = []
		for part: int in MAX_SPARKS + 1:
			var instance: MeshInstance3D = MeshInstance3D.new()
			instance.mesh = quad
			instance.material_override = _material
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			instance.visible = false
			instance.set_instance_shader_parameter(&"is_flash", 1.0 if part == 0 else 0.0)
			add_child(instance)
			parts.append(instance)
		_bursts.append(parts)
		_ages.append(-1.0)
	config.changed.connect(_apply_config)
	_apply_config()
	set_process(false)


## Fires a burst at the collision's point. Connected to the ball's `wall_hit`.
func burst(collision: Collision3D) -> void:
	if collision.speed < config.min_impact_speed:
		return
	var burst_strength: float = clampf(
		inverse_lerp(config.min_impact_speed, config.full_impact_speed, collision.speed), 0.0, 1.0
	)
	if is_nan(burst_strength):  # the two speeds are equal: every burst is the biggest
		burst_strength = 1.0
	var index: int = _next
	_next = (_next + 1) % BURSTS
	var parts: Array = _bursts[index]
	var count: int = clampi(
		roundi(lerpf(config.amount_soft, config.amount_hard, burst_strength)), 1, MAX_SPARKS
	)
	var spread: float = deg_to_rad(config.spread_degrees)
	var reach: float = config.distance * lerpf(config.soft_distance_share, 1.0, burst_strength)
	var biggest: float = config.size * lerpf(config.soft_size_share, 1.0, burst_strength)
	var randomness: float = config.distance_randomness
	for part: int in parts.size():
		var instance: MeshInstance3D = parts[part]
		instance.position = collision.point
		instance.set_instance_shader_parameter(&"age", 0.0)
		instance.set_instance_shader_parameter(&"hit_normal", collision.normal)
		if part == 0:
			instance.visible = config.has_flash
			continue
		var spark: int = part - 1
		instance.visible = spark < count
		if spark >= count:
			continue
		var share: float = 0.5 if count == 1 else float(spark) / (count - 1)
		var angle: float = (share - 0.5) * spread + _random.randf_range(-1.0, 1.0) * ANGLE_JITTER
		var length: float = biggest * lerpf(config.size_min_share, 1.0, _random.randf())
		var start_spread: float = 1.0 - randomness * 0.4 + randomness * 0.8 * _random.randf()
		var travel_spread: float = 1.0 - randomness * 0.5 + randomness * _random.randf()
		var curve: float = deg_to_rad(config.curve_degrees) * _random.randf_range(-1.0, 1.0)
		instance.set_instance_shader_parameter(&"curve", curve)
		instance.set_instance_shader_parameter(&"fan_angle", angle)
		instance.set_instance_shader_parameter(&"length_m", length)
		instance.set_instance_shader_parameter(
			&"start_offset", config.start_distance * maxf(0.0, start_spread) + length * 0.5
		)
		instance.set_instance_shader_parameter(&"travel", reach * maxf(0.1, travel_spread))
		instance.set_instance_shader_parameter(&"burst_strength", burst_strength)
	_ages[index] = 0.0
	set_process(true)


## Whether any burst is still showing.
func is_showing() -> bool:
	for age: float in _ages:
		if age >= 0.0:
			return true
	return false


## Seeds the sparks' randomness, so a check sees the same burst every time.
func set_seed(value: int) -> void:
	_random.seed = value


func _process(delta: float) -> void:
	var lifetime: float = maxf(config.get_lifetime(), config.flash_time)
	for burst_index: int in BURSTS:
		var age: float = _ages[burst_index]
		if age < 0.0:
			continue
		age += delta
		var parts: Array = _bursts[burst_index]
		if age > lifetime:
			age = -1.0
			for instance: MeshInstance3D in parts:
				instance.visible = false
		else:
			for instance: MeshInstance3D in parts:
				if instance.visible:
					instance.set_instance_shader_parameter(&"age", age)
		_ages[burst_index] = age
	if not is_showing():
		set_process(false)


func _apply_config() -> void:
	_material.set_shader_parameter(&"color", config.color)
	_material.set_shader_parameter(&"width", config.width)
	_material.set_shader_parameter(&"tail_sharpness", config.tail_sharpness)
	_material.set_shader_parameter(&"stretch", config.stretch)
	_material.set_shader_parameter(&"drift_speed", config.drift_speed)
	_material.set_shader_parameter(&"size_at_end", config.size_at_end)
	_material.set_shader_parameter(&"pop_time", config.pop_time)
	_material.set_shader_parameter(&"flight_time", config.flight_time)
	_material.set_shader_parameter(&"hold_time", config.hold_time)
	_material.set_shader_parameter(&"fade_time", config.fade_time)
	_material.set_shader_parameter(&"flash_radius", config.flash_radius)
	_material.set_shader_parameter(&"flash_time", config.flash_time)
