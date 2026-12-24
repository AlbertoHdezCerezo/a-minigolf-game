extends GdUnitTestSuite
## UiPanel: it pads its content as its surface in the theme says, and tells its material,
## when it has one, the surface's colours and corners, its size and how solid it is. It
## keeps its own copy of the material. ARC-21, ARC-20.

const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")

const AT: Vector2 = Vector2(40.0, 60.0)
const CONTENT: Vector2 = Vector2(100.0, 20.0)

var _root: UiRoot
var _panel: UiPanel
var _content: Control
var _glass: ShaderMaterial


func before_test() -> void:
	_root = auto_free(UiRootFixture.make())
	_glass = UiRootFixture.glass()
	_panel = UiPanel.new()
	_panel.material = _glass
	_panel.position = AT
	_content = Control.new()
	_content.custom_minimum_size = CONTENT
	_panel.add_child(_content)
	_root.add_child(_panel)
	add_child(_root)
	# The container fits its content on the next frame.
	await get_tree().process_frame


func test_its_material_is_told_the_tint_and_rim_of_the_colours() -> void:
	assert_object(_uniform(&"tint")).is_equal(_root.ui_theme.on_dark.background)
	assert_object(_uniform(&"rim_color")).is_equal(_root.ui_theme.on_dark.border)


func test_over_another_background_its_colours_follow() -> void:
	_root.background = Color.WHITE

	assert_object(_uniform(&"rim_color")).is_equal(_root.ui_theme.on_light.border)


func test_a_panel_is_a_pill() -> void:
	assert_float(_uniform(&"corner_radius")).is_equal(UiScalesConfig.FULL_RADIUS)


func test_a_card_has_the_corners_and_the_colours_of_the_card() -> void:
	_panel.theme_type_variation = UiThemeConfig.CARD

	assert_float(_uniform(&"corner_radius")).is_equal(_root.ui_theme.scales.radius_md)
	assert_object(_uniform(&"tint")).is_equal(_root.ui_theme.card.own_background)


func test_its_material_is_told_a_border_of_a_pixel_and_a_half() -> void:
	_root.ui_theme.panel.border_width = 1.5
	_root.ui_theme.panel.emit_changed()

	var told: float = (_panel.material as ShaderMaterial).get_shader_parameter(&"rim_width")
	assert_float(told).is_equal(1.5)


func test_an_outline_stays_inside_its_box() -> void:
	var box := Rect2(10.0, 20.0, 80.0, 30.0)

	var points: PackedVector2Array = UiPanel.outline_of(box, 15.0)

	assert_int(points.size()).is_equal(UiPanel.CORNER_POINTS * 4)
	for point: Vector2 in points:
		assert_bool(box.grow(0.001).has_point(point)).is_true()


func test_an_empty_box_has_no_outline() -> void:
	assert_int(UiPanel.outline_of(Rect2(0.0, 0.0, -1.0, 4.0), 2.0).size()).is_equal(0)


func test_a_square_corner_is_one_point() -> void:
	assert_int(UiPanel.outline_of(Rect2(0.0, 0.0, 8.0, 4.0), 0.0).size()).is_equal(4)


func test_its_material_is_its_own_copy() -> void:
	assert_object(_panel.material).is_not_same(_glass)
	assert_object((_panel.material as ShaderMaterial).shader).is_same(_glass.shader)
	assert_object(_glass.get_shader_parameter(&"size")).is_null()


func test_its_material_is_told_its_size() -> void:
	assert_vector(_uniform(&"size")).is_equal(_panel.size)


func test_its_material_is_told_how_solid_it_is() -> void:
	_panel.opacity = 0.25

	assert_float(_uniform(&"opacity")).is_equal(0.25)


func test_its_content_is_padded_as_its_surface_says() -> void:
	var scales: UiScalesConfig = _root.ui_theme.scales

	assert_vector(_panel.size).is_equal(CONTENT + Vector2(scales.space_md, scales.space_sm) * 2.0)
	assert_vector(_content.position).is_equal(Vector2(scales.space_md, scales.space_sm))


func test_without_padding_its_content_reaches_its_edges() -> void:
	_panel.has_padding = false
	await get_tree().process_frame

	assert_vector(_content.position).is_equal(Vector2.ZERO)


func test_without_a_material_it_is_padded_all_the_same() -> void:
	var flat := UiPanel.new()
	var content := Control.new()
	flat.add_child(content)
	_root.add_child(flat)
	await get_tree().process_frame

	var scales: UiScalesConfig = _root.ui_theme.scales
	assert_object(flat.material).is_null()
	assert_vector(content.position).is_equal(Vector2(scales.space_md, scales.space_sm))


func _uniform(parameter: StringName) -> Variant:
	return (_panel.material as ShaderMaterial).get_shader_parameter(parameter)
