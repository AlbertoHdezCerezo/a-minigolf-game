extends GdUnitTestSuite
## LevelEditorBiomePanel: it lists every colour and number of the biome, changes the colour
## picked by its code and its hue, saturation and light, sets each change on the biome at
## once, and asks for the biome to be saved.

const BLUE: Color = Color("#4080BF")

var _panel: LevelEditorBiomePanel
var _biome: BiomeConfig
var _asked: Array[String]


func before_test() -> void:
	_panel = auto_free(LevelEditorBiomePanel.new())
	add_child(_panel)
	_biome = BiomeLibrary.new().read(&"rose_terrace").biome
	_asked = []
	_panel.changed.connect(func() -> void: _asked.append("changed"))
	_panel.save_wanted.connect(func() -> void: _asked.append("save"))
	_panel.delete_requested.connect(func() -> void: _asked.append("delete"))
	_panel.closed.connect(func() -> void: _asked.append("closed"))


func test_every_colour_and_number_of_the_biome_has_a_row() -> void:
	_panel.open_panel(_biome)

	assert_bool(_panel.visible).is_true()
	var rows: int = 0
	for section: StringName in BiomeFile.SECTIONS:
		var part: EditableConfig = _biome.get(section)
		for setting: Dictionary in part.get_editable_properties():
			var usage: int = setting["usage"]
			if usage & (PROPERTY_USAGE_GROUP | PROPERTY_USAGE_SUBGROUP) != 0:
				continue
			rows += 1
			var list: String = "Colours" if setting["type"] == TYPE_COLOR else "Numbers"
			assert_object(_row(list, "%s_%s" % [section, setting["name"]])).is_not_null()
	assert_int(rows).is_greater(25)
	assert_str(_name().text).is_equal("Rose terrace")


func test_a_row_is_named_in_plain_words() -> void:
	assert_str(LevelEditorBiomePanel.name_of(&"sky", "center_color")).is_equal("Sky centre")
	assert_str(LevelEditorBiomePanel.name_of(&"palette", "floor_top_color")).is_equal("Floor top")
	assert_str(LevelEditorBiomePanel.name_of(&"depth", "color")).is_equal("Depth")
	assert_str(LevelEditorBiomePanel.name_of(&"sun", "elevation_degrees")).is_equal("Sun elevation")
	assert_str(LevelEditorBiomePanel.name_of(&"fog", "strength")).is_equal("Fog strength")


func test_a_colour_is_its_hue_saturation_and_light() -> void:
	_assert_color(LevelEditorBiomePanel.from_hsl(Vector3(210.0 / 360.0, 0.5, 0.5)), BLUE)
	_assert_color(LevelEditorBiomePanel.from_hsl(Vector3(0.3, 0.0, 0.4)), Color(0.4, 0.4, 0.4))
	_assert_color(LevelEditorBiomePanel.from_hsl(Vector3(0.3, 1.0, 1.0)), Color.WHITE)
	for color: Color in [BLUE, Color("#F2542D"), Color.BLACK, Color.WHITE, Color.GRAY]:
		_assert_color(LevelEditorBiomePanel.from_hsl(LevelEditorBiomePanel.to_hsl(color)), color)
	var parts: Vector3 = LevelEditorBiomePanel.to_hsl(BLUE)
	assert_vector(parts).is_equal_approx(Vector3(210.0 / 360.0, 0.5, 0.5), Vector3.ONE * 0.005)


func test_the_first_colour_is_picked_and_a_click_picks_another() -> void:
	_panel.open_panel(_biome)
	var first: BaseButton = _row("Colours", "palette_ground_top_color")
	var other: BaseButton = _row("Colours", "palette_floor_top_color")
	assert_that(_panel.get_picked_color()).is_equal(_biome.palette.ground_top_color)
	assert_float(first.modulate.a).is_equal(1.0)
	assert_float(other.modulate.a).is_equal_approx(LevelEditorBiomePanel.ROW_STRENGTH, 0.001)

	other.pressed.emit()

	assert_that(_panel.get_picked_color()).is_equal(_biome.palette.floor_top_color)
	assert_str(_code().text).is_equal(_biome.palette.floor_top_color.to_html(false).to_upper())
	assert_float(first.modulate.a).is_equal_approx(LevelEditorBiomePanel.ROW_STRENGTH, 0.001)
	assert_float(other.modulate.a).is_equal(1.0)
	assert_array(_asked).is_empty()


func test_the_sliders_show_the_colour_picked() -> void:
	_biome.sky.center_color = BLUE
	_panel.open_panel(_biome)

	_panel.pick_color(&"sky", "center_color")

	assert_float(_slider("Hue").value).is_equal(210.0)
	assert_float(_slider("Saturation").value).is_equal(50.0)
	assert_float(_slider("Light").value).is_equal(50.0)
	_assert_color(_slider("Hue").knob, Color(0.0, 0.5, 1.0))
	_assert_color(_slider("Light").knob, BLUE)
	assert_that(_slider("Light").track[0]).is_equal(Color.BLACK)
	assert_that(_slider("Light").track[2]).is_equal(Color.WHITE)
	_assert_color(_slider("Saturation").track[0], Color(0.5, 0.5, 0.5))
	assert_str(_code().text).is_equal("4080BF")


func test_a_slider_changes_the_colour_on_the_biome_at_once() -> void:
	_biome.sky.center_color = BLUE
	_panel.open_panel(_biome)
	_panel.pick_color(&"sky", "center_color")

	_slider("Light").value = 75.0

	_assert_color(_biome.sky.center_color, Color(0.625, 0.75, 0.875))
	assert_str(_code().text).is_equal("A0BFDF")
	assert_array(_asked).is_equal(["changed"])


func test_a_grey_keeps_the_hue_it_had() -> void:
	_biome.sky.center_color = BLUE
	_panel.open_panel(_biome)
	_panel.pick_color(&"sky", "center_color")

	_slider("Saturation").value = 0.0
	_assert_color(_biome.sky.center_color, Color(0.5, 0.5, 0.5))
	assert_float(_slider("Hue").value).is_equal(210.0)
	_slider("Saturation").value = 50.0

	_assert_color(_biome.sky.center_color, BLUE)


func test_a_code_typed_sets_the_colour() -> void:
	_panel.open_panel(_biome)
	_panel.pick_color(&"palette", "floor_top_color")

	_type_code("#12ab56")

	assert_that(_biome.palette.floor_top_color).is_equal(Color("#12AB56"))
	assert_str(_code().text).is_equal("#12AB56")
	assert_float(_slider("Hue").value).is_equal(147.0)
	assert_array(_asked).is_equal(["changed"])


func test_a_code_that_is_not_a_colour_changes_nothing() -> void:
	_panel.open_panel(_biome)
	var before: Color = _panel.get_picked_color()

	_type_code("12 zab")

	assert_str(_code().text).is_equal("12AB")
	assert_that(_panel.get_picked_color()).is_equal(before)
	assert_array(_asked).is_empty()

	_slider("Hue").grabbed.emit()

	assert_str(_code().text).is_equal(before.to_html(false).to_upper())


func test_a_colour_can_be_picked_and_set_by_name() -> void:
	_panel.open_panel(_biome)

	_panel.pick_color(&"palette", "floor_top_color")
	_panel.set_picked_color(Color("#123456"))

	assert_that(_biome.palette.floor_top_color).is_equal(Color("#123456"))
	assert_str(_code().text).is_equal("123456")
	assert_array(_asked).is_equal(["changed"])


func test_a_number_has_a_slider_within_the_limits_of_its_setting() -> void:
	_panel.open_panel(_biome)
	var slider: LevelEditorBiomeSlider = _row("Numbers", "fog_strength").get_node("Slider")
	assert_float(slider.min_value).is_equal(0.0)
	assert_float(slider.max_value).is_equal(1.0)
	assert_float(slider.step).is_equal(0.01)
	assert_float(slider.value).is_equal(_biome.fog.strength)

	slider.value = 0.25

	assert_float(_biome.fog.strength).is_equal(0.25)
	assert_str(slider.tooltip_text).is_equal("0.25")
	assert_array(_asked).is_equal(["changed"])
	var elevation: LevelEditorBiomeSlider = _row("Numbers", "sun_elevation_degrees").get_node(
		"Slider"
	)
	assert_float(elevation.max_value).is_equal(90.0)
	assert_str(elevation.tooltip_text).ends_with("°")


func test_a_number_fades_into_the_first_colour_of_its_part() -> void:
	_panel.open_panel(_biome)
	var depth: LevelEditorBiomeSlider = _row("Numbers", "depth_strength").get_node("Slider")
	var fog: LevelEditorBiomeSlider = _row("Numbers", "fog_strength").get_node("Slider")
	assert_that(depth.knob).is_equal(_biome.depth.color)
	assert_that(depth.track[0]).is_equal(Color(_biome.depth.color, 0.0))
	assert_that(fog.knob).is_equal(LevelEditorLook.INK)

	_panel.pick_color(&"depth", "color")
	_panel.set_picked_color(BLUE)

	assert_that(depth.knob).is_equal(BLUE)


func test_the_name_of_the_biome_is_typed() -> void:
	_panel.open_panel(_biome)

	_name().text_changed.emit("  Pink hill ")

	assert_str(_biome.resource_name).is_equal("Pink hill")


func test_it_asks_for_a_save_a_moment_after_a_change_and_when_it_closes() -> void:
	_panel.open_panel(_biome)
	var slider: LevelEditorBiomeSlider = _row("Numbers", "fog_strength").get_node("Slider")

	slider.value = 0.5
	slider.value = 0.6
	await get_tree().create_timer(LevelEditorBiomePanel.SAVE_DELAY + 0.2).timeout
	assert_array(_asked).is_equal(["changed", "changed", "save"])

	slider.value = 0.7
	_button("Done").pressed.emit()
	_panel.close_panel()

	assert_bool(_panel.visible).is_false()
	assert_array(_asked).is_equal(["changed", "changed", "save", "changed", "save", "closed"])


func test_closing_without_a_change_asks_for_no_save() -> void:
	_panel.open_panel(_biome)

	_panel.close_panel()

	assert_array(_asked).is_equal(["closed"])


func test_delete_asks_first() -> void:
	_panel.open_panel(_biome)
	assert_bool(_button("Sure").visible).is_false()

	_button("Delete").pressed.emit()
	assert_array(_asked).is_empty()
	assert_bool(_button("Sure").visible).is_true()
	assert_bool(_button("Done").visible).is_false()
	_button("Cancel").pressed.emit()
	assert_bool(_button("Sure").visible).is_false()
	assert_bool(_button("Delete").visible).is_true()
	assert_array(_asked).is_empty()

	_button("Delete").pressed.emit()
	_button("Sure").pressed.emit()

	assert_array(_asked).is_equal(["delete"])


func test_opening_again_forgets_a_delete_not_answered() -> void:
	_panel.open_panel(_biome)
	_button("Delete").pressed.emit()

	_panel.open_panel(_biome)

	assert_bool(_button("Sure").visible).is_false()
	assert_bool(_button("Done").visible).is_true()


## The row called [param row_name] of the list called [param list], or null: a row on its
## way out does not count.
func _row(list: String, row_name: String) -> Control:
	for row: Node in _panel.find_child(list, true, false).get_children():
		if row.name == row_name and not row.is_queued_for_deletion():
			return row as Control
	return null


func _slider(slider_name: String) -> LevelEditorBiomeSlider:
	return _panel.find_child(slider_name, true, false)


func _button(button_name: String) -> LevelEditorButton:
	return _panel.find_child(button_name, true, false)


func _name() -> LineEdit:
	return _panel.find_child("Name", true, false)


func _code() -> LineEdit:
	return _panel.find_child("Code", true, false)


## Colours worked out from hue, saturation and light are a hair off those written as codes.
func _assert_color(color: Color, wanted: Color) -> void:
	assert_vector(Vector3(color.r, color.g, color.b)).is_equal_approx(
		Vector3(wanted.r, wanted.g, wanted.b), Vector3.ONE * 0.01
	)


## Types [param text] as the code of the colour picked.
func _type_code(text: String) -> void:
	_code().text = text
	_code().text_changed.emit(text)
