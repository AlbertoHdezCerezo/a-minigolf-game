extends GdUnitTestSuite
## LevelEditorLoop, the view: the slider zooms it, and the outline of the phone lies over what
## the game would show on one, at any zoom. EDIT-04, LVL-03, PLAT-07.

const LOOP: PackedScene = preload("res://scenes/core/editor/level_editor/level_editor_loop.tscn")
const PIXEL: Vector2 = Vector2.ONE * 0.5

var _loop: LevelEditorLoop
var _view: LevelEditorView
var _controls: LevelEditorViewControls
var _camera: Camera3D


func before_test() -> void:
	_loop = auto_free(LOOP.instantiate())
	_loop.library = HoleLibrary.new(
		PackedStringArray([HoleLibrary.SHIPPED_DIRECTORY, "user://test_level_editor_loop_view"])
	)
	_view = _loop.get_node("%View")
	var rig: CameraRig = _view.get_node("%CameraRig")
	rig.config = rig.config.duplicate()
	rig.config.zoom_smoothing_time = 0.0
	add_child(_loop)
	_loop.start()
	_controls = (_loop.get_node("%Tabs") as LevelEditorTabs).get_hud().get_view_controls()
	_camera = get_viewport().get_camera_3d()


func test_the_slider_zooms_the_view() -> void:
	var size: float = _camera.size

	_controls.zoom_changed.emit(2.0)
	await _eased()
	assert_float(_camera.size).is_equal_approx(size / 2.0, 0.01)

	var depth: float = _camera.far
	_controls.zoom_changed.emit(0.5)
	await _eased()
	assert_float(_camera.size).is_equal_approx(size * 2.0, 0.01)
	# More of the grid shows, as far back too.
	assert_float(_camera.far).is_equal_approx(depth * 2.0, 0.01)
	assert_float(_controls.zoom).is_equal_approx(0.5, 0.001)


func test_the_phone_shows_whole_and_the_level_comes_back_after_it() -> void:
	var screen: Rect2 = get_viewport().get_visible_rect()
	assert_bool(_outline().visible).is_false()

	_controls.toggle_phone_frame()
	await _eased()
	assert_bool(_outline().visible).is_true()
	assert_float(_view.phone_rect().size.y).is_equal_approx(screen.size.y * _view.phone_share, 0.5)

	_controls.toggle_phone_frame()
	await _eased()
	assert_bool(_outline().visible).is_false()
	assert_float(_controls.zoom).is_equal_approx(1.0, 0.001)


func test_the_phone_shows_whole_in_another_tab_too() -> void:
	_controls.toggle_phone_frame()

	_loop.open_new()
	await _eased()

	assert_float(_view.phone_rect().size.y).is_equal_approx(
		get_viewport().get_visible_rect().size.y * _view.phone_share, 0.5
	)


func test_the_cursor_stays_under_a_pointer_that_is_still_while_the_view_zooms() -> void:
	var at: Vector2 = get_viewport().get_visible_rect().size * 0.35
	var controller: LevelEditorController = _loop.controller
	controller.pointer_moved.emit(at, false)
	var before: Vector2i = _view.cell_at(at)
	var cursor: Node3D = _view.get_node("%Cursor")
	var outline: PackedVector2Array = (cursor as LevelEditorCursor).outline_in(Basis.IDENTITY)

	_controls.toggle_phone_frame()
	await _eased()

	assert_that(_view.cell_at(at)).is_not_equal(before)
	assert_that((cursor as LevelEditorCursor).outline_in(Basis.IDENTITY)).is_not_equal(outline)


## The same level framed by the game's camera on a screen as large as the phone's.
func test_what_is_inside_the_phone_is_what_the_game_shows_on_one() -> void:
	var phone: SubViewport = auto_free(SubViewport.new())
	phone.size = Vector2i(LevelEditorView.PHONE_SCREEN)
	add_child(phone)
	var rig: CameraRig = auto_free(
		(load("res://scenes/core/world/camera_rig/camera_rig.tscn") as PackedScene).instantiate()
	)
	rig.screen = DeviceScreen.new(LevelEditorView.PHONE_SCREEN, LevelEditorView.PHONE_SAFE_AREA)
	phone.add_child(rig)
	var bounds: AABB = _view.get_build().playing_bounds
	rig.frame(bounds)
	_controls.zoom_changed.emit(0.6)
	await _eased()

	var rect: Rect2 = _view.phone_rect()
	for index: int in 8:
		var corner: Vector3 = bounds.get_endpoint(index)
		var in_game: Vector2 = phone.get_camera_3d().unproject_position(corner)
		var in_editor: Vector2 = _camera.unproject_position(corner)
		(
			assert_vector((in_editor - rect.position) / rect.size * LevelEditorView.PHONE_SCREEN)
			. is_equal_approx(in_game, PIXEL)
		)


func _outline() -> Control:
	var hud: LevelEditorHud = (_loop.get_node("%Tabs") as LevelEditorTabs).get_hud()
	return hud.find_children("*", "LevelEditorPhoneFrame", true, false)[0]


## With no smoothing time the zoom is there on the next frame.
func _eased() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
