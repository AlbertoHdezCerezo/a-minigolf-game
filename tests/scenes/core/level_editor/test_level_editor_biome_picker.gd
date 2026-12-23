extends GdUnitTestSuite
## LevelEditorBiomePicker: the level's biome with its swatch, the list it opens, New biome
## after the others, and Edit biome for a biome of the person's own.

var _picker: LevelEditorBiomePicker
var _asked: Array[String]


func before_test() -> void:
	_picker = auto_free(LevelEditorBiomePicker.new())
	add_child(_picker)
	_asked = []
	_picker.biome_picked.connect(func(index: int) -> void: _asked.append("pick %d" % index))
	_picker.new_requested.connect(func() -> void: _asked.append("new"))
	_picker.edit_requested.connect(func() -> void: _asked.append("edit"))
	var sky := PackedColorArray([Color.NAVY_BLUE, Color.DARK_SLATE_BLUE, Color.BLACK])
	_picker.show_biomes(["Dusk garden", "Rose terrace", "Mine"], [sky, sky, sky], 1, false)


func test_it_shows_the_picked_biome_alone_until_it_is_opened() -> void:
	assert_array(_names()).is_equal(["Picked"])
	assert_str(_picker.get_node("Picked").get_meta(&"text")).is_equal("Rose terrace")


func test_a_click_opens_the_other_biomes_with_new_biome_after_them() -> void:
	(_picker.get_node("Picked") as BaseButton).pressed.emit()

	assert_bool(_picker.is_open()).is_true()
	assert_array(_names()).is_equal(["Picked", "Biome0", "Biome2", "New"])
	assert_str(_picker.get_node("New").get_meta(&"text")).is_equal("New biome")


func test_picking_a_biome_asks_for_it_and_closes_the_list() -> void:
	_picker.set_open(true)

	(_picker.get_node("Biome2") as BaseButton).pressed.emit()

	assert_array(_asked).is_equal(["pick 2"])
	assert_bool(_picker.is_open()).is_false()


func test_new_biome_asks_for_one_and_closes_the_list() -> void:
	_picker.set_open(true)

	(_picker.get_node("New") as BaseButton).pressed.emit()

	assert_array(_asked).is_equal(["new"])
	assert_bool(_picker.is_open()).is_false()


func test_a_biome_of_the_persons_own_can_be_edited() -> void:
	assert_object(_picker.get_node_or_null("Edit")).is_null()

	_picker.show_biomes(["Dusk garden", "Mine"], [], 1, true)
	(_picker.get_node("Edit") as BaseButton).pressed.emit()

	assert_array(_asked).is_equal(["edit"])


func _names() -> Array[String]:
	var names: Array[String] = []
	for child: Node in _picker.get_children():
		if not child.is_queued_for_deletion():
			names.append(String(child.name))
	return names


func test_showing_the_same_biomes_again_keeps_the_rows() -> void:
	var sky := PackedColorArray([Color.NAVY_BLUE, Color.DARK_SLATE_BLUE, Color.BLACK])
	var row: Node = _picker.get_child(0)

	_picker.show_biomes(["Dusk garden", "Rose terrace", "Mine"], [sky, sky, sky], 1, false)

	assert_bool(is_instance_valid(row) and not row.is_queued_for_deletion()).is_true()
