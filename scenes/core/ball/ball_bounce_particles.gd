class_name BallBounceParticles
extends Node3D
## The sparks where the ball hits a wall: a few water drops that pop out of the hit, fly a short
## way and fade as they drift on, with a quick flash under them. A harder hit makes a bigger
## burst; a hit slower than the config's minimum makes none. BALL-07, ARC-09.
##
## A pool of BURSTS bursts takes the hits in turn, so a new hit cuts a burst still showing short
## only when it is the fourth within one lifetime: then it takes the oldest. The parts are in
## sparks/: BallSparkBurst shows one burst, BallSparkLayout says where its drops go, and
## BallSparkMaterials holds what they are drawn with.

## Bursts in the pool: enough for a ball rattling in a corner.
const BURSTS: int = 3

## The look and feel of the bursts (DBG-01).
@export var config: BallBounceParticlesConfig

var _materials: BallSparkMaterials
var _bursts: Array[BallSparkBurst] = []
## The burst the next hit takes.
var _next: int = 0
var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	if config == null:
		config = BallBounceParticlesConfig.new()
	_stay_in_the_world()
	_materials = BallSparkMaterials.new(config)
	_render_bursts()


## Fires a burst at the collision's point. Connected to the ball's `wall_hit`.
func burst(collision: Collision3D) -> void:
	if collision.speed < config.min_impact_speed:
		return
	var burst_strength: float = _burst_strength_of(collision.speed)
	var layouts: Array[BallSparkLayout] = BallSparkLayout.from_config(
		config, burst_strength, _random
	)
	_next_burst().fire(collision, layouts)


## Whether any burst is still showing.
func is_showing() -> bool:
	for spark_burst: BallSparkBurst in _bursts:
		if spark_burst.is_showing():
			return true
	return false


## Seeds the sparks' randomness, so a check or the particle lab sees the same burst every time.
func set_seed(value: int) -> void:
	_random.seed = value


## The bursts stay on their hits while the ball, their parent, moves on.
func _stay_in_the_world() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	# A burst is put on its hit and never moves: interpolating it would draw a new burst between
	# the last hit and this one for a frame. The bursts and their quads take this mode from here.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _render_bursts() -> void:
	for index: int in BURSTS:
		_bursts.append(_render_burst())


func _render_burst() -> BallSparkBurst:
	var spark_burst: BallSparkBurst = BallSparkBurst.new(config, _materials)
	add_child(spark_burst)
	return spark_burst


## 0 for a hit at the minimum speed, 1 for one at the full speed or faster.
func _burst_strength_of(speed: float) -> float:
	if is_equal_approx(config.min_impact_speed, config.full_impact_speed):
		return 1.0  # no range to place the speed in: every burst is a full one
	var strength: float = inverse_lerp(config.min_impact_speed, config.full_impact_speed, speed)
	return clampf(strength, 0.0, 1.0)


## The bursts in turn, so the one taken is always the oldest.
func _next_burst() -> BallSparkBurst:
	var spark_burst: BallSparkBurst = _bursts[_next]
	_next = (_next + 1) % BURSTS
	return spark_burst
