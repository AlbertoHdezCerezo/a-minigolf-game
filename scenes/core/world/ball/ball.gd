class_name Ball
extends RigidBody3D
## The golf ball: a rigid body the physics engine moves. The engine does gravity, collisions
## and bounces, and turns the ball as it rolls; this script adds what makes it a minigolf
## ball: rolling resistance, the rest rule, the signals for what happened, and its look.
## BALL-01, BALL-02, BALL-03, BALL-04, BALL-05, BALL-06, BALL-07, BALL-09, BALL-10, FLOW-07,
## FLOW-09, ARC-08, ARC-09.

## A shot sent the ball off with `velocity`.
signal shot_taken(velocity: Vector3)
## The ball has stayed still long enough and can be shot again (BALL-10).
signal came_to_rest
## The ball hit a wall. Sent from inside the physics step.
signal wall_hit(collision: Collision3D)
## The ball touched the ground after a flight. Sent from inside the physics step.
signal landed(collision: Collision3D)
## The ball lost the ground: off a ledge, a kicker or into the cup.
signal left_ground

## A ground normal at least this upright is level ground.
const LEVEL_GROUND: float = 0.9995

## The ball's tuning, applied to the body at start and whenever it changes (DBG-01).
@export var config: BallConfig

## True once the ball has stayed still long enough: only then can it be shot (BALL-10).
var is_at_rest: bool = true
## True while the ball touches the ground.
var is_grounded: bool = false
## Whether the ball stands still where it is, with its sounds: let go, it moves on as it did
## (FLOW-09).
var is_held: bool = false:
	set(value):
		if value == is_held:
			return
		is_held = value
		_feedback.process_mode = PROCESS_MODE_DISABLED if is_held else PROCESS_MODE_INHERIT
		if is_held:
			_hold()
		else:
			_let_go()
## The mesh that shows the ball: what a mirror of the ball draws again.
var shown: MeshInstance3D:
	get:
		return _mesh

var _still_point: Vector3 = Vector3.ZERO
var _still_time: float = 0.0
var _velocity_before: Vector3 = Vector3.ZERO
var _was_touching_wall: bool = false
## How the ball moved when it was held.
var _held_velocity: Vector3 = Vector3.ZERO
var _held_spin: Vector3 = Vector3.ZERO
## Whether the picture of the ball is somewhere else than the ball.
var _is_shown_away: bool = false
## The body the ball last stood on: what it rolls against, for its feedback.
var _ground_body: Object

@onready var _shape: CollisionShape3D = %CollisionShape3D
@onready var _mesh: MeshInstance3D = %Mesh
@onready var _feedback: BallFeedback = %Feedback
@onready var _cutout: OcclusionCutout = %OcclusionCutout


func _ready() -> void:
	if config == null:
		config = BallConfig.new()
	physics_material_override = PhysicsMaterial.new()
	config.changed.connect(_apply_config)
	sleeping_state_changed.connect(_on_sleeping_state_changed)
	wall_hit.connect(_feedback.hit_wall)
	landed.connect(_feedback.land)
	shot_taken.connect(_feedback.shoot)
	_apply_config()
	sleeping = true


func _integrate_forces(ball_physics_state: PhysicsDirectBodyState3D) -> void:
	if is_held:
		return
	if is_at_rest:
		if _is_held_by_the_ground(ball_physics_state):
			ball_physics_state.linear_velocity = Vector3.ZERO
			ball_physics_state.angular_velocity = Vector3.ZERO
			ball_physics_state.sleeping = true  # asleep, gravity no longer drags it down the slope
			return
		if ball_physics_state.linear_velocity.length() <= config.rest_speed:
			return
		# A ball put down where it can't stay, on a steep slope or in the air, rolls off on its
		# own: it moves, and rolls and comes to rest like a shot ball.
		_start_moving(ball_physics_state.linear_velocity)
	var ground_normal: Vector3 = _read_collisions(ball_physics_state)
	if is_at_rest:  # a listener of an impact placed the ball
		return
	var was_grounded: bool = is_grounded
	is_grounded = ground_normal != Vector3.ZERO
	if was_grounded and not is_grounded:
		left_ground.emit()
	if is_grounded:
		_resist_rolling(ball_physics_state, ground_normal)
	_update_rest(ball_physics_state)
	_velocity_before = ball_physics_state.linear_velocity


func _physics_process(_delta: float) -> void:
	# A ball at rest stands on the ground: its roll dies away at once, also after a reset
	# mid-roll, instead of playing on as over a hop.
	if is_grounded or is_at_rest:
		_feedback.roll_on(_ground_body if is_instance_valid(_ground_body) else null)
	else:
		_feedback.leave_ground()


## Puts the ball at `point`, at rest. Used for the tee and for resets (FLOW-01, FLOW-03).
func place_at(point: Vector3) -> void:
	is_at_rest = true
	is_grounded = false
	_was_touching_wall = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_held_velocity = Vector3.ZERO
	_held_spin = Vector3.ZERO
	global_position = point
	sleeping = true
	reset_physics_interpolation()  # no smear from the old position
	_feedback.stop_being_ready()  # put down, not come to rest: no pulse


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


## Shows that the ball can be hit again: its feedback answers once (BALL-09). Ignored unless
## the ball is at rest. Whoever knows the ball is neither holed nor lost calls it.
func show_ready() -> void:
	if not is_at_rest:
		return
	_feedback.become_ready()


## Shows the ball [param offset] away from where it lies, [param size] as large, and not at all at
## 0. Only its picture goes there: the ball stays where it is, at rest (FLOW-07).
func show_away(offset: Vector3, size: float = 1.0) -> void:
	if not _is_shown_away:
		_is_shown_away = true
		# It is moved on screen frames, not on physics ticks.
		_mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mesh.visible = size > 0.0
	_cutout.is_enabled = _mesh.visible
	if _mesh.visible:
		_mesh.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * size), global_position)
		_mesh.global_position += offset


## Shows the ball where it lies again, after [method show_away].
func show_in_place() -> void:
	if not _is_shown_away:
		return
	_is_shown_away = false
	_mesh.transform = Transform3D.IDENTITY
	_mesh.visible = true
	_mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_mesh.reset_physics_interpolation()
	_cutout.is_enabled = true


## Lets what hides the ball be cut away, or not: off, the cutout closes with its fade (SCN-07).
func set_cutout_enabled(is_enabled: bool) -> void:
	_cutout.is_enabled = is_enabled


## Whether a ball at rest stays where it is: it stands on ground gentle enough for rolling
## resistance to hold it. Gravity pulls a rolling ball down a slope with 5/7 of its pull along
## the slope; the resistance pushes back with its share of the pull into the ground.
func _is_held_by_the_ground(ball_physics_state: PhysicsDirectBodyState3D) -> bool:
	for contact: int in ball_physics_state.get_contact_count():
		var normal: Vector3 = ball_physics_state.get_contact_local_normal(contact)
		if _is_wall(normal):
			continue
		var along_slope: float = sqrt(maxf(1.0 - normal.y * normal.y, 0.0))
		if along_slope * 5.0 / 7.0 <= config.rolling_resistance * normal.y:
			return true
	return false


## Kinematic, it stays among the bodies of its world: the cup or the water it is in still has it.
func _hold() -> void:
	_held_velocity = linear_velocity
	_held_spin = angular_velocity
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true


func _let_go() -> void:
	freeze = false
	linear_velocity = _held_velocity
	angular_velocity = _held_spin
	sleeping = is_at_rest


func _start_moving(velocity: Vector3) -> void:
	is_at_rest = false
	_feedback.stop_being_ready()  # shot or rolling off by itself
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
	_feedback.ball_radius = config.radius
	_mesh.set_instance_shader_parameter(&"color", config.color)
	mass = config.mass
	gravity_scale = config.gravity / _engine_gravity()
	physics_material_override.bounce = config.bounce
	physics_material_override.friction = config.friction


## Reads this step's collisions: signals the impacts, and returns the normal of the ground
## under the ball, or Vector3.ZERO when it touches none. A surface steeper than the ground angle
## is a wall, a flatter one is ground.
func _read_collisions(ball_physics_state: PhysicsDirectBodyState3D) -> Vector3:
	var ground_normal: Vector3 = Vector3.ZERO
	var is_touching_wall: bool = false
	for collision: Collision3D in Collision3D.from_body(self, _velocity_before):
		if _is_wall(collision.normal):
			is_touching_wall = true
			if not _was_touching_wall and _is_impact(collision):
				wall_hit.emit(collision)
				_roll_off_the_wall(ball_physics_state)
		else:
			ground_normal = collision.normal
			_ground_body = collision.collider
			if not is_grounded and _is_impact(collision):
				landed.emit(collision)
	_was_touching_wall = is_touching_wall
	return ground_normal


## Whether a surface with this normal is a wall: steeper than the ground angle.
func _is_wall(normal: Vector3) -> bool:
	return Collision3D.slope_degrees_of(normal) > config.max_ground_angle_degrees


## Whether a collision is hard enough to count as an impact.
func _is_impact(collision: Collision3D) -> bool:
	return collision.speed > config.min_impact_speed


## A ball that rolls into a wall still spins forwards after the bounce, and that spin would eat
## most of its speed. It leaves the wall rolling instead, so a bank shot carries (BALL-03).
func _roll_off_the_wall(ball_physics_state: PhysicsDirectBodyState3D) -> void:
	var rolling: Vector3 = Vector3.UP.cross(ball_physics_state.linear_velocity) / config.radius
	ball_physics_state.angular_velocity = rolling


## Slows a rolling ball, and its spin with it, without ever pushing it back.
func _resist_rolling(ball_physics_state: PhysicsDirectBodyState3D, ground_normal: Vector3) -> void:
	var speed: float = ball_physics_state.linear_velocity.length()
	if speed <= 0.0:
		return
	var slowdown: float = (
		config.rolling_resistance * config.gravity * ground_normal.y * ball_physics_state.step
	)
	# Only on level ground: on a slope a weaker resistance would let the ball creep for ever.
	if speed < config.glide_speed and ground_normal.y >= LEVEL_GROUND:
		slowdown *= maxf(speed / config.glide_speed, config.glide_resistance_share)
	var kept: float = maxf(1.0 - slowdown / speed, 0.0)
	ball_physics_state.linear_velocity *= kept
	ball_physics_state.angular_velocity *= kept


## Counts how long the ball has stayed in one small spot, and stops it after rest_time (BALL-10).
func _update_rest(ball_physics_state: PhysicsDirectBodyState3D) -> void:
	var still_distance: float = config.rest_speed * config.rest_time
	if ball_physics_state.transform.origin.distance_to(_still_point) > still_distance:
		_still_point = ball_physics_state.transform.origin
		_still_time = 0.0
		return
	_still_time += ball_physics_state.step
	if _still_time < config.rest_time:
		return
	ball_physics_state.linear_velocity = Vector3.ZERO
	ball_physics_state.angular_velocity = Vector3.ZERO
	ball_physics_state.sleeping = true
	is_at_rest = true
	came_to_rest.emit()


## The engine can put a still ball to sleep before the rest rule does: that is rest too.
func _on_sleeping_state_changed() -> void:
	if sleeping and not is_at_rest and not is_held:
		is_at_rest = true
		came_to_rest.emit()


func _engine_gravity() -> float:
	return ProjectSettings.get_setting("physics/3d/default_gravity")
