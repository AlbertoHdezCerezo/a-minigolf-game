extends GdUnitTestSuite
## The ball on the baked Tower Stair: it rolls across the joins of each surface without leaving
## it, where the source's blocks meet in decks, landings and corners. Shots stop at the first
## wall, and away from the crests of the ramps, where a fast ball flies off by design. LVL-05,
## SCN-01, ARC-05, BALL-02.

const Fairway := preload("res://tests/scenes/core/course/test_prototype_level_fixture.gd")
const LEVEL_SCENE: PackedScene = preload("res://scenes/core/course/prototype_level.tscn")
const BALL_SCENE: PackedScene = preload("res://scenes/core/ball/ball.tscn")
## Shots run faster than real time with the physics step kept at 1/60 s, as in the ball's tests.
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
const MAX_STEPS: int = 600
## The ball settles a hair into or above the floor; a hop lifts it further than this (#21).
const HOP_TOLERANCE: float = 0.002
const SPEED: float = 1.0
## Just past the crest of the climb, before the floor of the turn-in begins.
const TOP_OF_THE_CLIMB: float = 3.505
## Every shot crosses at least a corner's square before it is done.
const MIN_TRAVEL: float = 0.15

var _course: Course
var _ball: Ball
var _has_hit_wall: bool = false
## Whether every impact so far was against the walls' body, not an edge of the floor.
var _were_impacts_on_walls: bool = true
## How far the last shot went before it stopped being measured.
var _travelled: float = 0.0


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_has_hit_wall = false
	_were_impacts_on_walls = true
	_travelled = 0.0
	_course = LEVEL_SCENE.instantiate()
	add_child(_course)
	auto_free(_course)
	_ball = BALL_SCENE.instantiate()
	_course.add_child(_ball)
	_ball.wall_hit.connect(_on_ball_wall_hit)
	await get_tree().physics_frame


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_a_ball_rolls_across_the_tee_deck_up_to_the_first_flight() -> void:
	# From the tee to just before the crest of the first flight.
	var lift: float = await _roll(0.17, 0.0, Vector3.ZERO, 0.18)

	assert_float(lift).is_less(HOP_TOLERANCE)
	assert_float(_travelled).is_greater(MIN_TRAVEL)


func test_a_ball_rolls_across_the_first_landing_into_the_bank_corner() -> void:
	var lift: float = await _roll(0.75, 0.05, Vector3.ZERO, INF)

	assert_float(lift).is_less(HOP_TOLERANCE)
	assert_float(_travelled).is_greater(MIN_TRAVEL)
	assert_bool(_has_hit_wall).is_true()
	assert_bool(_were_impacts_on_walls).is_true()


func test_a_ball_rolls_diagonally_across_the_square_corner() -> void:
	var lift: float = await _roll(1.75, 0.08, Vector3(0.6, 0.0, 0.8), INF)

	assert_float(lift).is_less(HOP_TOLERANCE)
	assert_float(_travelled).is_greater(MIN_TRAVEL)
	assert_bool(_has_hit_wall).is_true()
	assert_bool(_were_impacts_on_walls).is_true()


func test_a_ball_rolls_across_the_lowest_level_into_the_bank_corner() -> void:
	var lift: float = await _roll(2.8, -0.05, Vector3.ZERO, INF)

	assert_float(lift).is_less(HOP_TOLERANCE)
	assert_float(_travelled).is_greater(MIN_TRAVEL)
	assert_bool(_has_hit_wall).is_true()
	assert_bool(_were_impacts_on_walls).is_true()


func test_a_ball_rolls_across_the_top_of_the_climb_into_the_turn_in() -> void:
	var lift: float = await _roll(TOP_OF_THE_CLIMB, 0.04, Vector3.ZERO, INF)

	assert_float(lift).is_less(HOP_TOLERANCE)
	assert_float(_travelled).is_greater(MIN_TRAVEL)
	assert_bool(_has_hit_wall).is_true()
	assert_bool(_were_impacts_on_walls).is_true()


## Shoots from `distance` along the fairway and `lateral` to its side, along the fairway or in
## `heading` when it is given, until the ball hits a wall, has rolled `reach` or stops. Returns
## the most the ball ever rose above the surface under it.
func _roll(distance: float, lateral: float, heading: Vector3, reach: float) -> float:
	var start: Vector3 = Fairway.point(distance, lateral)
	var floor_hit: Dictionary = _surface_below(start + Vector3.UP)
	var floor_point: Vector3 = floor_hit["position"]
	var floor_normal: Vector3 = floor_hit["normal"]
	_ball.place_at(floor_point + floor_normal * _ball.config.radius)
	var direction: Vector3 = Fairway.direction(distance) if heading == Vector3.ZERO else heading
	_ball.shoot(direction.normalized() * SPEED)
	var origin: Vector3 = _ball.global_position
	var lift: float = 0.0
	for step: int in MAX_STEPS:
		await get_tree().physics_frame
		if _has_hit_wall or _ball.is_at_rest:
			break
		if _ball.global_position.distance_to(origin) > reach:
			break
		lift = maxf(lift, _lift())
		_travelled = _ball.global_position.distance_to(origin)
	return lift


## How far the ball's bottom is from the surface under it, measured along that surface's normal.
func _lift() -> float:
	var hit: Dictionary = _surface_below(_ball.global_position)
	if hit.is_empty():
		return INF
	var point: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	return (_ball.global_position - point).dot(normal) - _ball.config.radius


func _surface_below(from: Vector3) -> Dictionary:
	return Fairway.surface_below(_course.get_world_3d().direct_space_state, from)


## Read at once: the impact is reused (Ball.wall_hit). A short ray into the surface it touched
## tells a wall from a sharp edge of the floor.
func _on_ball_wall_hit(impact: BallImpactData) -> void:
	_has_hit_wall = true
	var start: Vector3 = impact.point + impact.normal * 0.005
	var query := PhysicsRayQueryParameters3D.create(
		start, start - impact.normal * 0.01, Course.WALLS_LAYER
	)
	if _course.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		_were_impacts_on_walls = false
