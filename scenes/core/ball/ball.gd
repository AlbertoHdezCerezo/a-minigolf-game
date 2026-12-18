class_name Ball
extends RigidBody3D
## The golf ball: a rigid body the physics engine moves. The engine does gravity, collisions
## and bounces, and turns the ball as it rolls; this script adds what makes it a minigolf
## ball: rolling resistance, the rest rule, the signals for what happened, and its look.
## BALL-01, BALL-02, BALL-03, BALL-04, BALL-05, BALL-07, BALL-10, ARC-08, ARC-09.

## A shot sent the ball off with `velocity`.
signal shot_taken(velocity: Vector3)
## The ball has stayed still long enough and can be shot again (BALL-10).
signal came_to_rest
## The ball hit a wall. Sent from inside the physics step; `impact` is reused for the next
## impact, so read it at once and keep no reference.
signal wall_hit(impact: BallImpactData)
## The ball touched the ground after a flight. Same rules as `wall_hit` for `impact`.
signal landed(impact: BallImpactData)
## The ball lost the ground: off a ledge, a kicker or into the cup.
signal left_ground

## The ball's tuning, applied to the body at start and whenever it changes (DBG-01).
@export var config: BallConfig

## True once the ball has stayed still long enough: only then can it be shot (BALL-10).
var is_at_rest: bool = true
## True while the ball touches the ground.
var is_grounded: bool = false

var _still_point: Vector3 = Vector3.ZERO
var _still_time: float = 0.0
var _velocity_before: Vector3 = Vector3.ZERO
var _was_touching_wall: bool = false
## Reused for every impact, so a step makes no new object (ARC-01).
var _impact: BallImpactData = BallImpactData.new()

@onready var _shape: CollisionShape3D = %CollisionShape3D
@onready var _mesh: MeshInstance3D = %Mesh
@onready var _bounce_particles: BallBounceParticles = %BounceParticles


func _ready() -> void:
	if config == null:
		config = BallConfig.new()
	physics_material_override = PhysicsMaterial.new()
	config.changed.connect(_apply_config)
	sleeping_state_changed.connect(_on_sleeping_state_changed)
	wall_hit.connect(_bounce_particles.burst)
	_apply_config()
	sleeping = true


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if is_at_rest:
		if _is_held(state):
			state.linear_velocity = Vector3.ZERO
			state.angular_velocity = Vector3.ZERO
			state.sleeping = true  # asleep, gravity no longer drags it down the slope
			return
		if state.linear_velocity.length() <= config.rest_speed:
			return
		# A ball put down where it can't stay, on a steep slope or in the air, rolls off on its
		# own: it moves, and rolls and comes to rest like a shot ball.
		_start_moving(state.linear_velocity)
	var ground_normal: Vector3 = _read_contacts(state)
	if is_at_rest:  # a listener of an impact placed the ball
		return
	var was_grounded: bool = is_grounded
	is_grounded = ground_normal != Vector3.ZERO
	if was_grounded and not is_grounded:
		left_ground.emit()
	if is_grounded:
		_resist_rolling(state, ground_normal)
	_update_rest(state)
	_velocity_before = state.linear_velocity


## Puts the ball at `point`, at rest. Used for the tee and for resets (FLOW-01, FLOW-03).
func place_at(point: Vector3) -> void:
	is_at_rest = true
	is_grounded = false
	_was_touching_wall = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_position = point
	sleeping = true
	reset_physics_interpolation()  # no smear from the old position


## Sends the ball off. Ignored unless the ball is at rest (SHOT-03).
func shoot(velocity: Vector3) -> void:
	if not is_at_rest:
		return
	_start_moving(velocity)
	sleeping = false
	linear_velocity = velocity
	# The putter sends the ball rolling, not sliding.
	angular_velocity = Vector3.UP.cross(velocity) / config.radius
	shot_taken.emit(velocity)


## Whether a ball at rest stays where it is: it stands on ground gentle enough for rolling
## resistance to hold it. Gravity pulls a rolling ball down a slope with 5/7 of its pull along
## the slope; the resistance pushes back with its share of the pull into the ground.
func _is_held(state: PhysicsDirectBodyState3D) -> bool:
	var max_ground_cosine: float = cos(deg_to_rad(config.max_ground_angle_degrees))
	for contact: int in state.get_contact_count():
		var normal: Vector3 = state.get_contact_local_normal(contact)
		if normal.y < max_ground_cosine:
			continue
		var along_slope: float = sqrt(maxf(1.0 - normal.y * normal.y, 0.0))
		if along_slope * 5.0 / 7.0 <= config.rolling_resistance * normal.y:
			return true
	return false


func _start_moving(velocity: Vector3) -> void:
	is_at_rest = false
	_still_point = global_position
	_still_time = 0.0
	_velocity_before = velocity
	_was_touching_wall = false  # a ball leaving rest against a wall hits it anew


func _apply_config() -> void:
	var sphere: SphereShape3D = _shape.shape
	sphere.radius = config.radius
	var sphere_mesh: SphereMesh = _mesh.mesh
	sphere_mesh.radius = config.radius
	sphere_mesh.height = config.radius * 2.0
	_mesh.set_instance_shader_parameter(&"color", config.color)
	mass = config.mass
	gravity_scale = config.gravity / _engine_gravity()
	physics_material_override.bounce = config.bounce
	physics_material_override.friction = config.friction


## Reads this step's contacts: signals the impacts, and returns the normal of the ground under
## the ball, or Vector3.ZERO when it touches none.
func _read_contacts(state: PhysicsDirectBodyState3D) -> Vector3:
	var max_ground_cosine: float = cos(deg_to_rad(config.max_ground_angle_degrees))
	var ground_normal: Vector3 = Vector3.ZERO
	var is_touching_wall: bool = false
	for contact: int in state.get_contact_count():
		var normal: Vector3 = state.get_contact_local_normal(contact)
		var speed_into: float = -_velocity_before.dot(normal)
		var is_ground: bool = normal.y >= max_ground_cosine
		if is_ground:
			ground_normal = normal
			if not is_grounded and speed_into > config.min_impact_speed:
				_emit_impact(landed, state, contact, speed_into, true)
		else:
			is_touching_wall = true
			if not _was_touching_wall and speed_into > config.min_impact_speed:
				_emit_impact(wall_hit, state, contact, speed_into, false)
				# A ball that rolls into a wall still spins forwards after the bounce, and
				# that spin would eat most of its speed. It leaves the wall rolling instead,
				# so a bank shot carries (BALL-03).
				state.angular_velocity = Vector3.UP.cross(state.linear_velocity) / config.radius
	_was_touching_wall = is_touching_wall
	return ground_normal


func _emit_impact(
	impact_signal: Signal,
	state: PhysicsDirectBodyState3D,
	contact: int,
	speed: float,
	is_landing: bool
) -> void:
	_impact.point = state.get_contact_collider_position(contact)
	_impact.normal = state.get_contact_local_normal(contact)
	_impact.speed = speed
	_impact.is_landing = is_landing
	impact_signal.emit(_impact)


## Slows a rolling ball, and its spin with it, without ever pushing it back.
func _resist_rolling(state: PhysicsDirectBodyState3D, ground_normal: Vector3) -> void:
	var speed: float = state.linear_velocity.length()
	if speed <= 0.0:
		return
	var slowdown: float = config.rolling_resistance * config.gravity * ground_normal.y * state.step
	var kept: float = maxf(1.0 - slowdown / speed, 0.0)
	state.linear_velocity *= kept
	state.angular_velocity *= kept


## Counts how long the ball has stayed in one small spot, and stops it after rest_time (BALL-10).
func _update_rest(state: PhysicsDirectBodyState3D) -> void:
	var still_distance: float = config.rest_speed * config.rest_time
	if state.transform.origin.distance_to(_still_point) > still_distance:
		_still_point = state.transform.origin
		_still_time = 0.0
		return
	_still_time += state.step
	if _still_time < config.rest_time:
		return
	state.linear_velocity = Vector3.ZERO
	state.angular_velocity = Vector3.ZERO
	state.sleeping = true
	is_at_rest = true
	came_to_rest.emit()


## The engine can put a still ball to sleep before the rest rule does: that is rest too.
func _on_sleeping_state_changed() -> void:
	if sleeping and not is_at_rest:
		is_at_rest = true
		came_to_rest.emit()


func _engine_gravity() -> float:
	return ProjectSettings.get_setting("physics/3d/default_gravity")
