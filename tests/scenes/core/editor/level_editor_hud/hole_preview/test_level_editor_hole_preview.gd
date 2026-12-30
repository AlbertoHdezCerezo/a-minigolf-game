extends GdUnitTestSuite
## LevelEditorHolePreview: it shows a small hole of its own under the biome it is given,
## or another hole it is given, and has the game show its biome again afterwards. What it
## draws is checked by eye. EDIT-13, EDIT-18, ARC-21.

const Parameters := preload("res://scenes/core/world/biome/biome_shader_parameters.gd")

var _preview: LevelEditorHolePreview


func before_test() -> void:
	_preview = auto_free(LevelEditorHolePreview.new())
	add_child(_preview)


func _biome(sky_top: Color) -> BiomeConfig:
	var biome := BiomeConfig.new()
	for section: StringName in BiomeFormat.SECTIONS:
		biome.set(section, BiomeFormat.new_part(section))
	biome.sky.top_color = sky_top
	return biome


func _one_tile() -> HoleData:
	var hole := HoleData.new()
	hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"floor"))
	return hole


func _sky_top() -> Color:
	var sky: ShaderMaterial = BiomeSky.ENVIRONMENT.sky.sky_material
	return sky.get_shader_parameter(&"top_color")


func test_it_shows_a_hole_with_a_tee_and_a_cup() -> void:
	var builds: Array[Node] = _preview.find_children("*", "HoleBuild", true, false)

	assert_int(builds.size()).is_equal(1)
	var build: HoleBuild = builds[0]
	assert_object(build.tee).is_not_null()
	assert_object(build.cup).is_not_null()


func test_the_hole_has_water_which_draws_its_mirror_only_with_a_picture() -> void:
	var builds: Array[Node] = _preview.find_children("*", "HoleBuild", true, false)
	var build: HoleBuild = builds[0]

	assert_int(build.waters.size()).is_equal(1)
	var water: Water = build.waters[0]
	var mirror: SubViewport = water.get_node("%Mirror")
	assert_bool(water.is_processing()).is_false()
	assert_int(mirror.render_target_update_mode).is_not_equal(SubViewport.UPDATE_ALWAYS)


func test_the_mirror_of_the_water_sees_as_the_camera_does_in_a_picture_of_another_shape() -> void:
	_preview.draw_under(_biome(Color.RED), Vector2i(100, 200))

	var mirror_camera: Camera3D = _preview.find_child("MirrorCamera", true, false)
	assert_float(mirror_camera.size).is_equal_approx(_preview.get_camera_3d().size, 0.001)


func test_its_sun_casts_shadows_so_the_floors_show_their_full_colour() -> void:
	var suns: Array[Node] = _preview.find_children("*", "DirectionalLight3D", true, false)

	assert_int(suns.size()).is_equal(1)
	assert_bool((suns[0] as DirectionalLight3D).shadow_enabled).is_true()


func test_a_picture_is_drawn_under_the_biome_it_is_given() -> void:
	_preview.draw_under(_biome(Color("#102030")))

	assert_that(_sky_top()).is_equal(Color("#102030"))


func test_a_picture_is_of_the_size_asked_for() -> void:
	_preview.draw_under(_biome(Color.RED), Vector2i(100, 200))

	assert_that(_preview.size).is_equal(Vector2i(100, 200))


func test_a_picture_of_another_shape_still_shows_all_of_the_hole() -> void:
	var camera: Camera3D = _preview.get_camera_3d()
	_preview.draw_under(_biome(Color.RED))
	var wide: float = camera.size

	_preview.draw_under(_biome(Color.RED), Vector2i(100, 200))

	# A view half as wide as tall is taller, so the hole still fits across it.
	assert_float(camera.size).is_greater(wide)


func test_the_walls_go_down_past_the_bottom_of_a_picture_of_any_shape() -> void:
	_preview.draw_under(_biome(Color.RED))
	assert_float(_highest_end_of_the_walls()).is_less(_bottom_of_the_picture())

	_preview.draw_under(_biome(Color.RED), LevelEditorBiomeDetails.game_screen_size())
	assert_float(_highest_end_of_the_walls()).is_less(_bottom_of_the_picture())


func test_a_hole_it_is_given_takes_the_place_of_the_one_before_and_is_not_changed() -> void:
	var hole: HoleData = _one_tile()

	_preview.show_hole(hole)
	await get_tree().process_frame

	var builds: Array[Node] = _preview.find_children("*", "HoleBuild", true, false)
	assert_int(builds.size()).is_equal(1)
	assert_object((builds[0] as HoleBuild).cup).is_null()
	assert_int(hole.ground_depth).is_equal(16)


func test_the_depth_of_the_ground_makes_a_hole_smaller_only_when_it_is_framed() -> void:
	var camera: Camera3D = _preview.get_camera_3d()
	_preview.is_ground_framed = false
	_preview.show_hole(_one_tile())
	var close: float = camera.size

	_preview.is_ground_framed = true
	_preview.show_hole(_one_tile())

	assert_float(camera.size).is_greater(close)


func test_a_hole_with_no_tiles_still_has_a_view() -> void:
	_preview.is_ground_framed = false

	_preview.show_hole(HoleData.new())

	assert_float(_preview.get_camera_3d().size).is_greater(0.0)


func test_the_biome_put_back_is_shown_again() -> void:
	_preview.draw_under(_biome(Color("#102030")))

	_preview.put_back(_biome(Color("#405060")))

	assert_that(_sky_top()).is_equal(Color("#405060"))


func test_the_biome_put_back_keeps_its_depth_its_fog_and_its_shadow_tint() -> void:
	var back: BiomeConfig = _biome(Color("#405060"))
	back.depth.strength = 0.4
	back.fog.strength = 0.7
	back.ambient.shadow_tint = Color("#8090a0")
	var drawn: BiomeConfig = _biome(Color("#102030"))
	drawn.depth = null
	drawn.fog = null
	drawn.ambient = null
	_preview.draw_under(drawn)
	assert_float(Parameters.read(Parameters.FOG_STRENGTH)).is_equal(0.0)

	_preview.put_back(back)
	await get_tree().process_frame

	assert_float(Parameters.read(Parameters.DEPTH_STRENGTH)).is_equal_approx(0.4, 0.001)
	assert_float(Parameters.read(Parameters.FOG_STRENGTH)).is_equal_approx(0.7, 0.001)
	assert_that(Parameters.read(Parameters.AMBIENT_SHADOW_TINT)).is_equal(Color("#8090a0"))


func test_it_writes_nothing_before_its_first_picture() -> void:
	var shown: BiomeConfig = _biome(Color("#405060"))
	shown.fog.strength = 0.7
	_preview.draw_under(shown)
	_preview.put_back(shown)
	await get_tree().process_frame

	var other: LevelEditorHolePreview = auto_free(LevelEditorHolePreview.new())
	add_child(other)
	await get_tree().process_frame

	assert_float(Parameters.read(Parameters.FOG_STRENGTH)).is_equal_approx(0.7, 0.001)
	assert_that(_sky_top()).is_equal(Color("#405060"))


func test_it_listens_to_no_biome_once_one_is_put_back() -> void:
	var drawn: BiomeConfig = _biome(Color("#102030"))
	var back: BiomeConfig = _biome(Color("#405060"))
	_preview.draw_under(drawn)

	_preview.put_back(back)
	await get_tree().process_frame

	assert_bool(drawn.changed.has_connections()).is_false()
	assert_bool(back.changed.has_connections()).is_false()
	assert_bool(back.fog.changed.has_connections()).is_false()


## Returns how high the bottom of the hole reaches in the view, at its highest corner.
func _highest_end_of_the_walls() -> float:
	var ground: MeshInstance3D = _preview.find_children("Floor", "MeshInstance3D", true, false)[0]
	var box: AABB = ground.global_transform * ground.get_aabb()
	var camera: Camera3D = _preview.get_camera_3d()
	var highest: float = -INF
	for index: int in 8:
		var corner: Vector3 = box.get_endpoint(index)
		if is_equal_approx(corner.y, box.position.y):
			highest = maxf(highest, camera.to_local(corner).y)
	return highest


## Returns where the view of the camera ends, under its middle.
func _bottom_of_the_picture() -> float:
	return -_preview.get_camera_3d().size * 0.5
