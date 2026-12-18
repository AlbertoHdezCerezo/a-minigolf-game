extends GdUnitTestSuite
## BallBounceParticles: bursts fired by hand at a node with a fresh config, checked by which
## sparks show, where, and with what settings. The look itself is the shader's and is checked in
## the particle lab. BALL-07, ARC-09, DBG-01.

const MIN_SPEED: float = 0.3
const FULL_SPEED: float = 3.0
const SOFT_SPARKS: int = 2
const HARD_SPARKS: int = 6

var _particles: BallBounceParticles
var _config: BallBounceParticlesConfig


func before_test() -> void:
	_config = BallBounceParticlesConfig.new()
	_config.min_impact_speed = MIN_SPEED
	_config.full_impact_speed = FULL_SPEED
	_config.amount_soft = SOFT_SPARKS
	_config.amount_hard = HARD_SPARKS
	_particles = auto_free(BallBounceParticles.new())
	_particles.config = _config
	_particles.set_seed(7)
	add_child(_particles)


func test_a_hit_slower_than_the_minimum_throws_nothing() -> void:
	_particles.burst(_hit(MIN_SPEED - 0.01))

	assert_bool(_particles.is_showing()).is_false()
	assert_int(_visible_sparks().size()).is_equal(0)


func test_a_harder_hit_throws_more_sparks_up_to_the_hardest() -> void:
	var softest: int = _sparks_of(_hit(MIN_SPEED))
	var middle: int = _sparks_of(_hit(1.6))
	var hardest: int = _sparks_of(_hit(FULL_SPEED * 3.0))

	assert_int(softest).is_equal(SOFT_SPARKS)
	assert_int(middle).is_between(SOFT_SPARKS + 1, HARD_SPARKS - 1)
	assert_int(hardest).is_equal(HARD_SPARKS)


func test_a_burst_shows_its_sparks_and_flash_on_the_hit_facing_out_of_the_wall() -> void:
	var hit: BallImpactData = _hit(FULL_SPEED)
	hit.point = Vector3(1.0, 0.02, -2.0)
	hit.normal = Vector3.LEFT

	_particles.burst(hit)

	var shown: Array[MeshInstance3D] = _visible_sparks()
	assert_int(shown.size()).is_equal(HARD_SPARKS + 1)  # the sparks and the flash
	for spark: MeshInstance3D in shown:
		assert_vector(spark.global_position).is_equal_approx(hit.point, Vector3.ONE * 0.0001)
		assert_vector(spark.get_instance_shader_parameter(&"hit_normal")).is_equal(Vector3.LEFT)
		assert_float(spark.get_instance_shader_parameter(&"age")).is_equal(0.0)


func test_sparks_fly_further_on_a_harder_hit() -> void:
	_config.distance_randomness = 0.0
	_particles.burst(_hit(MIN_SPEED))
	var soft: float = _travel_of(_visible_sparks()[1])
	_particles._process(_config.get_lifetime() + 0.1)  # gone, so only the next burst shows
	_particles.burst(_hit(FULL_SPEED))
	var hard: float = _travel_of(_visible_sparks()[1])

	assert_float(hard).is_equal_approx(_config.distance, 0.0001)
	assert_float(soft).is_less(hard)


func test_a_burst_ages_and_is_gone_after_its_lifetime() -> void:
	_particles.burst(_hit(FULL_SPEED))

	_particles._process(0.1)
	var spark: MeshInstance3D = _visible_sparks()[1]
	assert_float(spark.get_instance_shader_parameter(&"age")).is_equal_approx(0.1, 0.0001)
	_particles._process(_config.get_lifetime())

	assert_bool(_particles.is_showing()).is_false()
	assert_int(_visible_sparks().size()).is_equal(0)


func test_a_new_hit_takes_the_next_burst_and_leaves_the_last_one_showing() -> void:
	_particles.burst(_hit(FULL_SPEED))
	_particles._process(0.1)
	_particles.burst(_hit(FULL_SPEED))

	var ages: Array[float] = []
	for spark: MeshInstance3D in _visible_sparks():
		ages.append(spark.get_instance_shader_parameter(&"age"))
	assert_int(ages.size()).is_equal((HARD_SPARKS + 1) * 2)
	assert_array(ages).contains([0.0])
	assert_float(ages.max()).is_equal_approx(0.1, 0.0001)


func test_no_flash_when_the_config_turns_it_off() -> void:
	_config.has_flash = false

	_particles.burst(_hit(FULL_SPEED))

	assert_int(_visible_sparks().size()).is_equal(HARD_SPARKS)


func test_changed_settings_reach_the_shader_of_sparks_already_made() -> void:
	var spark: MeshInstance3D = _particles.get_child(1)
	var material: ShaderMaterial = spark.material_override

	_config.set_value(&"width", 0.3)
	_config.set_value(&"fade_time", 0.5)

	assert_float(material.get_shader_parameter(&"width")).is_equal_approx(0.3, 0.0001)
	assert_float(material.get_shader_parameter(&"fade_time")).is_equal_approx(0.5, 0.0001)


func _hit(speed: float) -> BallImpactData:
	var hit: BallImpactData = BallImpactData.new()
	hit.point = Vector3.ZERO
	hit.normal = Vector3.BACK
	hit.speed = speed
	return hit


## How many sparks a burst of the hit throws, with no other burst showing; the flash not counted.
func _sparks_of(hit: BallImpactData) -> int:
	_particles._process(_config.get_lifetime() + 0.1)
	_particles.burst(hit)
	return _visible_sparks().size() - 1


func _travel_of(spark: MeshInstance3D) -> float:
	return spark.get_instance_shader_parameter(&"travel")


## The sparks and flashes showing, in the order of the pool.
func _visible_sparks() -> Array[MeshInstance3D]:
	var shown: Array[MeshInstance3D] = []
	for child: Node in _particles.get_children():
		var part: MeshInstance3D = child as MeshInstance3D
		if part != null and part.visible:
			shown.append(part)
	return shown
