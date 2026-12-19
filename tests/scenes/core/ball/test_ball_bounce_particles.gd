extends GdUnitTestSuite
## BallBounceParticles: hits fired by hand at a node with a fresh config, checked by which of
## its bursts show. What a burst shows is BallSparkBurst's and where its drops go is
## BallSparkLayout's; each has its own spec. BALL-07, ARC-09.

const MIN_SPEED: float = 0.3
const FULL_SPEED: float = 3.0

var _particles: BallBounceParticles
var _config: BallBounceParticlesConfig


func before_test() -> void:
	_config = BallBounceParticlesConfig.new()
	_config.min_impact_speed = MIN_SPEED
	_config.full_impact_speed = FULL_SPEED
	_particles = auto_free(BallBounceParticles.new())
	_particles.config = _config
	_particles.set_seed(7)
	add_child(_particles)


func test_a_hit_slower_than_the_minimum_throws_nothing() -> void:
	_particles.burst(_hit(MIN_SPEED - 0.01))

	assert_bool(_particles.is_showing()).is_false()


func test_a_hit_from_the_minimum_speed_shows_a_burst_on_it() -> void:
	var hit: Collision3D = _hit(MIN_SPEED)
	hit.point = Vector3(1.0, 0.02, -2.0)

	_particles.burst(hit)

	assert_bool(_particles.is_showing()).is_true()
	var shown: Array[BallSparkBurst] = _bursts_showing()
	assert_int(shown.size()).is_equal(1)
	assert_vector(shown[0].global_position).is_equal_approx(hit.point, Vector3.ONE * 0.0001)


func test_a_harder_hit_throws_more_drops() -> void:
	_config.amount_soft = 2
	_config.amount_hard = 6

	_particles.burst(_hit(MIN_SPEED))
	_particles.burst(_hit(FULL_SPEED))

	var shown: Array[BallSparkBurst] = _bursts_showing()
	assert_int(_drops_of(shown[0])).is_equal(2)
	assert_int(_drops_of(shown[1])).is_equal(6)


func test_every_burst_is_a_full_one_when_the_two_speeds_are_the_same() -> void:
	_config.amount_soft = 2
	_config.amount_hard = 6
	_config.full_impact_speed = MIN_SPEED

	_particles.burst(_hit(MIN_SPEED))

	assert_int(_drops_of(_bursts_showing()[0])).is_equal(6)


func test_a_new_hit_takes_the_next_burst_and_leaves_the_last_one_showing() -> void:
	_particles.burst(_hit(FULL_SPEED))
	_particles.burst(_hit(FULL_SPEED))

	assert_int(_bursts_showing().size()).is_equal(2)


func test_a_hit_with_every_burst_showing_takes_the_oldest() -> void:
	for index: int in BallBounceParticles.BURSTS:
		_particles.burst(_hit(FULL_SPEED))
	var newest: Collision3D = _hit(FULL_SPEED)
	newest.point = Vector3(3.0, 0.0, 0.0)

	_particles.burst(newest)

	var bursts: Array[BallSparkBurst] = _bursts_showing()
	assert_int(bursts.size()).is_equal(BallBounceParticles.BURSTS)
	assert_vector(bursts[0].global_position).is_equal_approx(newest.point, Vector3.ONE * 0.0001)


func test_the_bursts_stay_on_their_hits_when_the_ball_moves_on() -> void:
	var ball: Node3D = auto_free(Node3D.new())
	add_child(ball)
	_particles.reparent(ball)
	var hit: Collision3D = _hit(FULL_SPEED)
	hit.point = Vector3(1.0, 0.0, 1.0)

	_particles.burst(hit)
	ball.global_position = Vector3(5.0, 0.0, 5.0)

	var shown: BallSparkBurst = _bursts_showing()[0]
	assert_vector(shown.global_position).is_equal_approx(hit.point, Vector3.ONE * 0.0001)


func _hit(speed: float) -> Collision3D:
	var hit: Collision3D = Collision3D.new()
	hit.point = Vector3.ZERO
	hit.normal = Vector3.BACK
	hit.speed = speed
	return hit


func _drops_of(spark_burst: BallSparkBurst) -> int:
	var drops: int = 0
	for child: Node in spark_burst.get_children():
		if child is BallSpark and (child as BallSpark).visible:
			drops += 1
	return drops


## The bursts showing, in the order of the pool.
func _bursts_showing() -> Array[BallSparkBurst]:
	var shown: Array[BallSparkBurst] = []
	for child: Node in _particles.get_children():
		var spark_burst: BallSparkBurst = child as BallSparkBurst
		if spark_burst != null and spark_burst.is_showing():
			shown.append(spark_burst)
	return shown
