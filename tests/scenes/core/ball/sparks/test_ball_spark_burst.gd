extends GdUnitTestSuite
## BallSparkBurst: one burst fired by hand with layouts made by hand, checked by which of its
## parts show and for how long. BALL-07.

var _burst: BallSparkBurst
var _config: BallBounceParticlesConfig


func before_test() -> void:
	_config = BallBounceParticlesConfig.new()
	_burst = auto_free(BallSparkBurst.new(_config, BallSparkMaterials.new(_config)))
	add_child(_burst)


func test_a_burst_shows_nothing_until_it_is_fired() -> void:
	assert_bool(_burst.is_showing()).is_false()
	assert_int(_parts_showing().size()).is_equal(0)


func test_a_burst_that_was_never_fired_does_not_age() -> void:
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool(_burst.is_processing()).is_false()
	assert_bool(_burst.is_showing()).is_false()


func test_a_fired_burst_sits_on_the_hit_and_shows_its_flash_and_a_drop_per_layout() -> void:
	var hit: Collision3D = _hit()
	hit.point = Vector3(1.0, 0.02, -2.0)

	_burst.fire(hit, _layouts(3))

	assert_bool(_burst.is_showing()).is_true()
	assert_vector(_burst.global_position).is_equal_approx(hit.point, Vector3.ONE * 0.0001)
	assert_int(_sparks_showing().size()).is_equal(3)
	assert_int(_parts_showing().size()).is_equal(4)  # the drops and the flash


func test_no_flash_when_the_config_turns_it_off() -> void:
	_config.has_flash = false

	_burst.fire(_hit(), _layouts(3))

	assert_int(_parts_showing().size()).is_equal(3)


func test_a_burst_fired_again_shows_only_the_drops_of_the_new_layouts() -> void:
	_burst.fire(_hit(), _layouts(5))

	_burst.fire(_hit(), _layouts(2))

	assert_int(_sparks_showing().size()).is_equal(2)


func test_a_burst_ages_its_parts_and_is_gone_after_its_lifetime() -> void:
	_burst.fire(_hit(), _layouts(3))

	_burst._process(0.1)
	for part: MeshInstance3D in _parts_showing():
		assert_float(part.get_instance_shader_parameter(&"age")).is_equal_approx(0.1, 0.0001)
	_burst._process(_config.get_lifetime())

	assert_bool(_burst.is_showing()).is_false()
	assert_int(_parts_showing().size()).is_equal(0)


func _hit() -> Collision3D:
	var hit: Collision3D = Collision3D.new()
	hit.normal = Vector3.BACK
	return hit


func _layouts(count: int) -> Array[BallSparkLayout]:
	var layouts: Array[BallSparkLayout] = []
	for index: int in count:
		layouts.append(BallSparkLayout.new(index, count))
	return layouts


func _sparks_showing() -> Array[MeshInstance3D]:
	return _parts_showing().filter(func(part: MeshInstance3D) -> bool: return part is BallSpark)


## The flash and the drops showing.
func _parts_showing() -> Array[MeshInstance3D]:
	var shown: Array[MeshInstance3D] = []
	for child: Node in _burst.get_children():
		var part: MeshInstance3D = child as MeshInstance3D
		if part != null and part.visible:
			shown.append(part)
	return shown
