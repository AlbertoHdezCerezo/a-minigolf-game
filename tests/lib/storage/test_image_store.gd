extends GdUnitTestSuite
## ImageStore: an image is saved to a file and loaded from it as a texture, once for everybody who
## has it; one that ships is saved with how to import it; and a file that is missing or no image is
## refused with the reason.

var _store := ImageStore.new()
var _folder: String
var _path: String


func before_test() -> void:
	_folder = create_temp_dir("images")
	_path = _folder.path_join("mine.png")


func after_test() -> void:
	clean_temp_dir()


func test_an_image_is_saved_to_a_file_and_loaded_as_a_texture() -> void:
	assert_int(_store.save_to(_image(4), _path)).is_equal(OK)

	assert_int(_loaded().get_width()).is_equal(4)
	assert_array(DirAccess.get_files_at(_folder)).contains_exactly(["mine.png"])


func test_what_is_no_image_is_not_saved() -> void:
	assert_int(_store.save_to("words", _path)).is_equal(ERR_INVALID_DATA)
	assert_int(_store.save_to(Image.new(), _path)).is_equal(ERR_INVALID_DATA)

	assert_bool(_store.has_file(_path)).is_false()


func test_one_somebody_has_is_read_once() -> void:
	_store.save_to(_image(4), _path)
	var first: Texture2D = _loaded()

	assert_object(_loaded()).is_same(first)


func test_one_saved_again_is_read_again() -> void:
	_store.save_to(_image(4), _path)
	var old: Texture2D = _loaded()

	_store.save_to(_image(6), _path)

	assert_int(_loaded().get_width()).is_equal(6)
	assert_int(old.get_width()).is_equal(4)


func test_one_that_ships_is_saved_with_how_to_import_it() -> void:
	assert_int(_store.save_to_import(_image(4), _path)).is_equal(OK)

	var settings := ConfigFile.new()
	settings.load(_path + ".import")
	assert_bool(settings.get_value("params", "compress/high_quality")).is_true()
	assert_int(_loaded().get_width()).is_equal(4)
	assert_array(_store.files_in(_folder)).contains_exactly(["mine.png"])


func test_an_image_is_deleted_with_how_to_import_it() -> void:
	_store.save_to_import(_image(4), _path)

	assert_int(_store.delete_file(_path)).is_equal(OK)

	assert_array(DirAccess.get_files_at(_folder)).is_empty()


func test_a_missing_file_is_refused() -> void:
	var parsed: Parsed = _store.load_from(_path)

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).contains("no file")


func test_a_file_that_is_no_image_is_refused() -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string("no image")
	file.close()

	var parsed: Parsed = _store.load_from(_path)

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).contains("not an image")


func _image(width: int) -> Image:
	return Image.create_empty(width, 8, false, Image.FORMAT_RGBA8)


func _loaded() -> Texture2D:
	return _store.load_from(_path).value
