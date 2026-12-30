extends GdUnitTestSuite
## SkyShapeLibrary: the sky designs that ship with the game load as the library would write
## them, and a design saved on this device is read back by its id. EDIT-13.

const SHIPPED: String = "user://test_sky_shape_library/shipped"
const SAVED: String = "user://test_sky_shape_library/saved"
const SHIPPED_IDS: Array[StringName] = [
	&"band_of_light",
	&"bowl",
	&"columns",
	&"dome",
	&"glow",
	&"low_centre",
	&"plain",
	&"rays_from_above",
	&"rays_from_below",
	&"soft_horizon",
	&"sun",
	&"turned",
]

var _library: SkyShapeLibrary


func before_test() -> void:
	_library = SkyShapeLibrary.new(PackedStringArray([SHIPPED, SAVED]))


func after_test() -> void:
	for folder: String in [SHIPPED, SAVED]:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
		DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(SHIPPED.get_base_dir())


func test_the_game_ships_with_its_shapes() -> void:
	var shipped := SkyShapeLibrary.new(PackedStringArray([SkyShapeLibrary.SHIPPED_DIRECTORY]))

	assert_array(shipped.ids()).is_equal(SHIPPED_IDS)


func test_every_shipped_shape_loads_and_is_written_as_the_library_would_write_it() -> void:
	var shipped := SkyShapeLibrary.new(PackedStringArray([SkyShapeLibrary.SHIPPED_DIRECTORY]))

	for id: StringName in SHIPPED_IDS:
		var file: Parsed = shipped.read(id)
		assert_str(file.error).override_failure_message("%s: %s" % [id, file.error]).is_empty()
		if file.value == null:
			continue
		var shape: SkyShapeConfig = file.value
		assert_str(shape.resource_name).is_not_empty()
		(
			assert_str(FileAccess.get_file_as_string(shipped.path_of(id)))
			. override_failure_message("%s is not written as the library writes it" % id)
			. is_equal(SkyShapeConfig.store.format.to_text(shape))
		)


func test_a_saved_shape_is_read_back_by_its_id() -> void:
	var rays := RaysSkyShapeConfig.new()
	rays.spread = 1.5

	assert_int(_library.save(&"mine", rays)).is_equal(OK)

	assert_array(_library.ids()).is_equal([&"mine"])
	assert_bool(_library.is_saved(&"mine")).is_true()
	var read: RaysSkyShapeConfig = _library.read(&"mine").value
	assert_float(read.spread).is_equal(1.5)


func test_a_shape_is_not_saved_under_a_name_that_is_not_an_id() -> void:
	assert_int(_library.save(&"../mine", BandsSkyShapeConfig.new())).is_equal(ERR_INVALID_PARAMETER)
