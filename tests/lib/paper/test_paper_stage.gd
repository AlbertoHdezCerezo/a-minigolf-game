extends GdUnitTestSuite
## PaperStage: a design pixel at z = 0 is a pixel of the screen wherever the camera stands, a
## finger finds its place on a piece that leans, and pieces cover each other in the order of
## the tree. Out of sight, neither it nor what is printed on its paper has a picture.
## FRONT-06, ARC-31, PLAT-07.

const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const TOLERANCE := Vector2.ONE * 0.05

var _stage: PaperStage


func before_test() -> void:
	_stage = auto_free(STAGE.instantiate())


func test_what_lies_flat_is_where_it_was_designed() -> void:
	var piece := Node3D.new()
	_stage.add_child(piece)
	add_child(_stage)
	var middle: Vector2 = get_viewport().get_visible_rect().size / 2.0

	var point: Vector2 = PaperStage.point_on(piece, middle + Vector2(120.0, -300.0))

	assert_vector(point).is_equal_approx(Vector2(120.0, 300.0), TOLERANCE)


func test_a_finger_finds_its_place_on_a_piece_that_leans() -> void:
	var piece := Node3D.new()
	piece.position = Vector3(40.0, -90.0, 30.0)
	piece.rotation_degrees = Vector3(12.0, -20.0, 35.0)
	_stage.add_child(piece)
	add_child(_stage)
	var on_piece := Vector2(25.0, 60.0)
	var shown: Vector2 = _stage.get_camera_3d().unproject_position(
		piece.to_global(Vector3(on_piece.x, on_piece.y, 0.0))
	)
	var on_screen: Vector2 = (
		shown * get_viewport().get_visible_rect().size / _stage.get_visible_rect().size
	)

	assert_vector(PaperStage.point_on(piece, on_screen)).is_equal_approx(on_piece, TOLERANCE)


func test_a_place_on_a_piece_shows_where_a_finger_finds_it() -> void:
	var piece := Node3D.new()
	piece.position = Vector3(40.0, -90.0, 30.0)
	piece.rotation_degrees = Vector3(12.0, -20.0, 35.0)
	_stage.add_child(piece)
	add_child(_stage)
	var on_piece := Vector2(25.0, 60.0)

	var shown: Vector2 = PaperStage.shown_at(piece, Vector3(on_piece.x, on_piece.y, 0.0))

	assert_vector(PaperStage.point_on(piece, shown)).is_equal_approx(on_piece, TOLERANCE)


func test_pieces_cover_each_other_in_the_order_of_the_tree() -> void:
	var under := PaperSheet.new()
	var group := Node3D.new()
	var between := PaperSheet.new()
	var over := PaperSheet.new()
	group.add_child(between)
	for node: Node3D in [under, group, over]:
		_stage.add_child(node)
	add_child(_stage)

	assert_int(_order_of(under)).is_less(_order_of(between))
	assert_int(_order_of(between)).is_less(_order_of(over))


func test_a_piece_that_comes_later_takes_its_place() -> void:
	var first := PaperSheet.new()
	_stage.add_child(first)
	add_child(_stage)
	var late := PaperSheet.new()

	_stage.add_child(late)
	_stage.move_child(late, 0)
	await get_tree().process_frame

	assert_int(_order_of(late)).is_less(_order_of(first))


func test_out_of_sight_neither_it_nor_its_prints_have_a_picture() -> void:
	var printed: PaperPrint = _add_print_deep_in(_stage)
	add_child(_stage)

	_stage.is_away = true
	assert_vector(_stage.size).is_equal(PaperStage.SMALLEST)
	assert_int(_stage.render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)
	assert_vector(printed.size).is_equal(PaperStage.SMALLEST)

	_stage.is_away = false
	assert_int(_stage.size.y).is_greater(PaperStage.SMALLEST.y)
	assert_int(_stage.render_target_update_mode).is_equal(SubViewport.UPDATE_ALWAYS)
	assert_int(printed.size.y).is_greater(PaperStage.SMALLEST.y)
	assert_int(printed.render_target_update_mode).is_equal(SubViewport.UPDATE_ONCE)


func test_away_from_the_start_its_prints_have_no_picture_until_it_is_back() -> void:
	var printed: PaperPrint = _add_print_deep_in(_stage)
	_stage.is_away = true
	add_child(_stage)
	assert_vector(_stage.size).is_equal(PaperStage.SMALLEST)
	assert_vector(printed.size).is_equal(PaperStage.SMALLEST)

	_stage.is_away = false

	assert_int(printed.size.y).is_greater(PaperStage.SMALLEST.y)


func test_a_print_follows_the_stage_it_comes_to() -> void:
	var other: PaperStage = auto_free(STAGE.instantiate())
	add_child(_stage)
	add_child(other)
	_stage.is_away = true

	var printed: PaperPrint = _add_print_deep_in(_stage)
	assert_vector(printed.size).is_equal(PaperStage.SMALLEST)

	printed.reparent(other)
	assert_int(printed.size.y).is_greater(PaperStage.SMALLEST.y)

	printed.reparent(_stage)
	assert_vector(printed.size).is_equal(PaperStage.SMALLEST)


func _add_print_deep_in(stage: PaperStage) -> PaperPrint:
	var sheet := PaperSheet.new()
	var printed := PaperPrint.new()
	sheet.add_child(printed)
	stage.add_child(sheet)
	return printed


func _order_of(sheet: PaperSheet) -> int:
	return sheet.material_override.render_priority
