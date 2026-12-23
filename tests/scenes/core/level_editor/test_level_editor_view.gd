extends GdUnitTestSuite
## LevelEditorView: it shows the session's level and follows its edits, zooms within its
## limits, turns without panning, finds the cell under a point of the screen on the active
## layer, and knows where the phone frame is.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")
const TILE: float = 0.25
const STEP: float = 0.0625
const TOLERANCE: float = 0.001

var _session: LevelEditorSession
var _view: LevelEditorView


func before_test() -> void:
	_session = LevelEditorSession.new(TILESET)
	_view = auto_free(LevelEditorView.new())
	add_child(_view)
	_view.show_session(_session)


func test_the_zoom_stays_within_its_limits() -> void:
	_view.zoom = 100.0
	assert_float(_view.zoom).is_equal(LevelEditorView.ZOOM_MAX)

	_view.zoom = 0.0
	assert_float(_view.zoom).is_equal(LevelEditorView.ZOOM_MIN)

	_view.zoom = 1.0
	_view.zoom_by(1.0)
	assert_float(_view.zoom).is_equal_approx(LevelEditorView.ZOOM_STEP, TOLERANCE)
	_view.zoom_by(-1.0)
	assert_float(_view.zoom).is_equal_approx(1.0, TOLERANCE)


func test_zooming_and_turning_keep_the_middle_of_the_level_in_the_middle() -> void:
	var middle: Vector2 = Vector2(get_viewport().get_visible_rect().size) * 0.5
	var changes: Array[bool] = []
	_view.view_changed.connect(func() -> void: changes.append(true))

	_view.zoom = 2.0
	_view.yaw_degrees += 130.0

	assert_int(changes.size()).is_equal(2)
	assert_vector(_view.screen_position(Vector3.ZERO)).is_equal_approx(middle, Vector2.ONE)


func test_the_phone_frame_is_centred_and_grows_with_the_zoom() -> void:
	var screen := Vector2(1280.0, 800.0)

	assert_vector(_view.phone_rect(screen).size).is_equal_approx(
		Vector2(306.0, 664.0), Vector2.ONE * TOLERANCE
	)
	assert_vector(_view.phone_rect(screen).get_center()).is_equal_approx(
		screen * 0.5, Vector2.ONE * TOLERANCE
	)
	_view.zoom = 2.0
	assert_float(_view.phone_rect(screen).size.y).is_equal_approx(1328.0, TOLERANCE)
	assert_float(_view.phone_rect(screen, 1.0).size.y).is_equal_approx(664.0, TOLERANCE)


func test_a_cell_is_in_the_phone_while_its_middle_shows_inside_the_frame() -> void:
	assert_bool(_view.is_in_phone(Vector2i(0, 0), 0)).is_true()
	assert_bool(_view.is_in_phone(Vector2i(3, -3), 0)).is_true()
	assert_bool(_view.is_in_phone(Vector2i(8, -8), 0)).is_false()
	assert_bool(_view.is_in_phone(Vector2i(40, 40), 0)).is_false()


func test_the_cell_under_a_point_is_found_on_the_active_layer() -> void:
	var edit: LevelEdit = _session.begin("Add layers")
	edit.add_layer(1)
	edit.add_layer(2)
	var cell := Vector2i(2, -3)

	for layer: int in 3:
		_session.active_layer = layer
		var on_screen: Vector2 = _view.screen_position(_view.cell_position(cell, layer))
		assert_vector(_view.cell_at(on_screen)).is_equal(cell)
		assert_float(_view.cell_position(cell, layer).y).is_equal_approx(layer * STEP, TOLERANCE)

	assert_vector(_view.cell_position(cell, 0)).is_equal_approx(
		Vector3(2 * TILE, 0.0, -3 * TILE), Vector3.ONE * TOLERANCE
	)


func test_a_point_of_the_screen_is_a_point_of_the_grid_and_a_cell_has_four_corners() -> void:
	var outline: PackedVector2Array = _view.cell_outline(Vector2i(1, 2), 0)
	var east_edge: Vector2 = (outline[1] + outline[2]) * 0.5

	assert_int(outline.size()).is_equal(4)
	assert_vector(_view.grid_point_at(east_edge)).is_equal_approx(
		Vector2(1.5, 2.0), Vector2.ONE * TOLERANCE
	)
	assert_vector(_view.grid_point_at(outline[0])).is_equal_approx(
		Vector2(0.5, 1.5), Vector2.ONE * TOLERANCE
	)
	assert_array(_view.edge_outline(Vector2i(1, 2), 0, GridSide.EAST)).is_equal(
		PackedVector2Array([outline[1], outline[2]])
	)


func test_the_level_is_built_again_when_it_changes_and_hidden_layers_are_left_out() -> void:
	var edit: LevelEdit = _session.begin("Place")
	edit.set_tile(0, Vector2i.ZERO, LevelTile.new(&"tee"))
	await get_tree().process_frame
	await get_tree().process_frame

	assert_object(_course().tee).is_not_null()
	_session.set_layer_hidden(0, true)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_object(_course().tee).is_null()


func test_a_ramp_can_be_shown_with_the_level_before_it_is_in_it() -> void:
	var edit: LevelEdit = _session.begin("Decks")
	edit.add_layer(1)
	edit.add_layer(2)
	edit.set_tile(0, Vector2i(0, 0), LevelTile.new(&"floor"))
	edit.set_tile(2, Vector2i(4, 0), LevelTile.new(&"floor"))
	_session.commit(edit)
	await get_tree().process_frame
	var half_way := Vector3(2 * TILE, STEP, 0.0)
	assert_bool(_course().occlusion_grid.hides(half_way, Vector3.UP, -1.0)).is_false()
	var built: Course = _course()

	_view.preview_ramp = LevelRamp.new(
		LevelRampEnd.new(0, Rect2i(0, 0, 1, 1), GridSide.EAST),
		LevelRampEnd.new(2, Rect2i(4, 0, 1, 1), GridSide.WEST)
	)
	await get_tree().process_frame

	# The course is built again, with a floor half way between the two tiles.
	assert_object(_course()).is_not_same(built)
	assert_bool(_course().occlusion_grid.hides(half_way, Vector3.UP, -1.0)).is_true()
	assert_int(_session.level.ramps.size()).is_equal(0)
	built = _course()

	# The same ramp given again builds nothing; none takes it away.
	_view.preview_ramp = _view.preview_ramp.duplicate()
	await get_tree().process_frame
	assert_object(_course()).is_same(built)
	_view.preview_ramp = null
	await get_tree().process_frame
	assert_bool(_course().occlusion_grid.hides(half_way, Vector3.UP, -1.0)).is_false()


func test_the_grid_lies_on_the_active_layer_and_can_be_hidden() -> void:
	var edit: LevelEdit = _session.begin("Add layer")
	edit.add_layer(1)
	var grid: MeshInstance3D = _view.get_node("Grid")

	_session.active_layer = 1
	_view.is_grid_visible = false

	assert_float(grid.position.y).is_equal_approx(STEP, 0.005)
	assert_bool(grid.visible).is_false()


func test_the_grid_is_drawn_in_the_ink_and_fainter_where_the_ink_stands_out_more() -> void:
	var grid: MeshInstance3D = _view.get_node("Grid")
	var material: ShaderMaterial = grid.material_override

	_view.show_grid_over(Color("#20202c"), Color.WHITE)

	var line: Color = material.get_shader_parameter(&"line_color")
	assert_float(line.r).is_equal(1.0)
	assert_float(line.a).is_equal_approx(LevelEditorView.GRID_OPACITY_FAINT, 0.001)
	assert_float(LevelEditorView.grid_opacity(Color("#6f8f8a"), Color.WHITE)).is_equal(
		LevelEditorView.GRID_OPACITY_STRONG
	)
	assert_float(LevelEditorView.grid_opacity(Color("#56707a"), Color.WHITE)).is_equal(
		LevelEditorView.GRID_OPACITY
	)


func test_the_sky_is_round_in_the_editor_and_banded_again_for_a_play_test() -> void:
	var biome: Biome = _view.find_children("*", "Biome", true, false)[0]
	assert_float(biome.sky_roundness).is_equal(1.0)

	_view.is_sky_round = false

	assert_float(biome.sky_roundness).is_equal(0.0)


func test_the_level_shows_in_its_biome() -> void:
	var edit: LevelEdit = _session.begin("Biome")
	edit.set_biome(&"moon_harbour")
	await get_tree().process_frame
	await get_tree().process_frame

	var expected: BiomeConfig = BiomeLibrary.new().read(&"moon_harbour").biome
	assert_object(_view.get_biome()).is_not_null()
	assert_str(_view.get_biome().sky.center_color.to_html()).is_equal(
		expected.sky.center_color.to_html()
	)


func test_a_biome_being_changed_shows_in_place_of_the_levels_file() -> void:
	await get_tree().process_frame
	var draft := BiomeConfig.new()
	draft.sky = SkyConfig.new()
	var changes: Array[bool] = []
	_view.view_changed.connect(func() -> void: changes.append(true))

	_view.show_biome_draft(draft)
	_session.level.biome = &"moon_harbour"
	_session.level_changed.emit()
	await get_tree().process_frame

	assert_object(_view.get_biome()).is_same(draft)
	assert_bool(changes.is_empty()).is_false()

	_view.show_biome_draft(null)
	await get_tree().process_frame

	assert_object(_view.get_biome()).is_not_same(draft)
	assert_str(_view.get_biome().resource_name).is_equal("Moon harbour")


func _course() -> Course:
	for child: Node in _view.get_children():
		if child is Course and not child.is_queued_for_deletion():
			var course: Course = child
			return course
	return null
