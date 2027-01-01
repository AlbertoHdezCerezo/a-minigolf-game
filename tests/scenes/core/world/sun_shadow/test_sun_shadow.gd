extends GdUnitTestSuite
## SunShadow: it draws the shadows of a hole only when the hole or the sun changes, lets that hole
## alone show them, and tells the shaders where the ball is drawn. SCN-05, BALL-09, ARC-10, PLAT-08.

const Parameters := preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const WITHIN: Vector4 = Vector4.ONE * 0.0001

var _shadow: SunShadow


func before_test() -> void:
	_shadow = auto_free(SunShadow.new())
	add_child(_shadow)


func test_a_hole_is_drawn_once_while_neither_it_nor_the_sun_changes() -> void:
	var build: HoleBuild = _hole()
	_shadow.show_hole(build)
	var drawn: SunShadowMap = _shadow.map

	_shadow.turn_to(Vector3.UP)
	_shadow.show_hole(build)
	_shadow.write()

	assert_object(drawn).is_not_null()
	assert_object(_shadow.map).is_same(drawn)


func test_another_sun_draws_it_again() -> void:
	_shadow.show_hole(_hole())
	var drawn: SunShadowMap = _shadow.map

	_shadow.turn_to(Vector3(1.0, 1.0, 0.0).normalized())

	assert_object(_shadow.map).is_not_same(drawn)


func test_another_hole_draws_its_own() -> void:
	_shadow.show_hole(_hole())
	var drawn: SunShadowMap = _shadow.map

	_shadow.show_hole(_hole())

	assert_object(_shadow.map).is_not_same(drawn)


func test_a_hole_on_its_way_out_is_not_drawn_again() -> void:
	var build := HoleBuild.new()
	build.playing_bounds = AABB(Vector3.ZERO, Vector3.ONE)
	add_child(build)
	_shadow.show_hole(build)
	var drawn: SunShadowMap = _shadow.map

	build.queue_free()
	_shadow.turn_to(Vector3(1.0, 1.0, 0.0).normalized())

	assert_object(_shadow.map).is_same(drawn)


func test_only_the_hole_it_shows_catches_the_shadows() -> void:
	var build: HoleBuild = _hole()
	var other: HoleBuild = _hole()

	_shadow.show_hole(build)

	assert_that(_surface(build).get_instance_shader_parameter(&"catches_sun_shadow")).is_equal(1.0)
	assert_that(_surface(other).get_instance_shader_parameter(&"catches_sun_shadow")).is_null()


func test_the_ball_it_follows_moves_its_shadow() -> void:
	var ball: MeshInstance3D = _ball(0.5)
	_shadow.follow_ball(ball)

	ball.position = Vector3(1.0, 2.0, 3.0)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_vector(_written_ball()).is_equal_approx(Vector4(1.0, 2.0, 3.0, 0.5), WITHIN)


func test_a_ball_it_does_not_follow_is_told_only_when_asked() -> void:
	var ball: MeshInstance3D = _ball(0.5)
	_shadow.ball_mesh = ball
	_shadow.write()

	ball.position = Vector3.ONE
	await get_tree().process_frame
	await get_tree().process_frame

	assert_vector(_written_ball()).is_equal_approx(Vector4(0.0, 0.0, 0.0, 0.5), WITHIN)


func test_the_shadow_grows_and_rises_with_the_pulse_of_the_ball() -> void:
	var ball: MeshInstance3D = _ball(0.5)
	ball.scale = Vector3.ONE * 2.0
	ball.set_instance_shader_parameter(&"pop_size", 1.25)
	ball.set_instance_shader_parameter(&"pop_lift", 0.1)
	_shadow.ball_mesh = ball

	_shadow.write()

	assert_vector(_written_ball()).is_equal_approx(Vector4(0.0, 0.1, 0.0, 1.25), WITHIN)


func test_a_hidden_ball_and_no_ball_cast_nothing() -> void:
	var ball: MeshInstance3D = _ball(0.5)
	_shadow.ball_mesh = ball
	ball.hide()
	_shadow.write()
	assert_float(_written_ball().w).is_equal(0.0)

	ball.show()
	_shadow.write()
	assert_float(_written_ball().w).is_equal(0.5)

	_shadow.ball_mesh = null
	_shadow.write()
	assert_float(_written_ball().w).is_equal(0.0)


func test_it_takes_what_it_wrote_with_it() -> void:
	_shadow.ball_mesh = _ball(0.5)
	_shadow.write()

	remove_child(_shadow)

	assert_float(_written_ball().w).is_equal(0.0)
	assert_that(Parameters.read(Parameters.SUN_SHADOW_AREA)).is_equal(Vector4.ZERO)
	# Back in the tree, so the framework frees it with the test and counts no orphan.
	add_child(_shadow)


func _written_ball() -> Vector4:
	return Parameters.read(Parameters.SUN_SHADOW_BALL)


func _hole() -> HoleBuild:
	var build: HoleBuild = auto_free(HoleBuild.new())
	build.playing_bounds = AABB(Vector3.ZERO, Vector3.ONE)
	var surface := MeshInstance3D.new()
	surface.mesh = BoxMesh.new()
	build.add_child(surface)
	add_child(build)
	return build


func _surface(build: HoleBuild) -> MeshInstance3D:
	return build.find_children("*", "MeshInstance3D", true, false)[0]


func _ball(radius: float) -> MeshInstance3D:
	var ball: MeshInstance3D = auto_free(MeshInstance3D.new())
	var sphere := SphereMesh.new()
	sphere.radius = radius
	ball.mesh = sphere
	ball.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(ball)
	return ball
