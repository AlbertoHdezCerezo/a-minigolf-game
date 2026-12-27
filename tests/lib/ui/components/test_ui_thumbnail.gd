extends GdUnitTestSuite
## UiThumbnail: a picture that can be picked. One that can be marked has a star: a press
## on the star marks it and is not a press on the picture. ARC-21, ARC-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const THUMBNAIL: PackedScene = preload("res://lib/ui/components/ui_thumbnail.tscn")
const AT: Vector2 = Vector2(100.0, 100.0)
const FAR: Vector2 = Vector2(300.0, 600.0)

var _stage: UiStage
var _thumbnail: UiThumbnail
var _presses: Array[bool] = []
var _marks: Array[bool] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_presses = []
	_marks = []
	_thumbnail = THUMBNAIL.instantiate()
	_thumbnail.picture = PlaceholderTexture2D.new()
	_stage.add(_thumbnail, AT, true)
	_thumbnail.pressed.connect(func() -> void: _presses.append(true))
	_thumbnail.marked.connect(func(is_marked: bool) -> void: _marks.append(is_marked))
	await get_tree().process_frame


func test_it_shows_its_picture() -> void:
	var picture: UiPicture = _thumbnail.get_node("%Picture")

	assert_object(picture.texture).is_same(_thumbnail.picture)


func test_without_a_name_it_is_its_picture_alone() -> void:
	var title: Label = _thumbnail.get_node("%Title")

	assert_bool(title.visible).is_false()


func test_it_shows_its_name_under_its_picture() -> void:
	var title: Label = _thumbnail.get_node("%Title")

	_thumbnail.title = "Moon harbour"

	assert_bool(title.visible).is_true()
	assert_str(title.text).is_equal("Moon harbour")


func test_a_press_on_it_says_pressed() -> void:
	_stage.screen.tap(0, _thumbnail.get_global_rect().end - Vector2(6.0, 6.0))

	assert_int(_presses.size()).is_equal(1)


func test_at_rest_it_has_no_outline_and_its_picture_is_a_little_faint() -> void:
	var picture: UiPicture = _thumbnail.get_node("%Picture")

	assert_float(_stage.border_of(_thumbnail).a).is_equal(0.0)
	assert_float(picture.self_modulate.a).is_equal_approx(_thumbnail.rest_strength, 0.001)


func test_picked_its_picture_is_whole() -> void:
	var picture: UiPicture = _thumbnail.get_node("%Picture")

	_thumbnail.is_picked = true

	assert_float(picture.self_modulate.a).is_equal(1.0)


func test_picked_it_has_a_ring_and_keeps_its_colours() -> void:
	_thumbnail.is_picked = true

	assert_object(_stage.border_of(_thumbnail)).is_equal(_stage.scheme.ink)
	assert_object(_stage.background_of(_thumbnail)).is_not_equal(_stage.scheme.ink)


func test_one_that_cannot_be_marked_has_no_star() -> void:
	assert_bool(_star().visible).is_false()


func test_marked_it_shows_its_star() -> void:
	_thumbnail.can_be_marked = true

	_thumbnail.is_marked = true

	assert_bool(_star().visible).is_true()
	assert_object(_star().icon).is_same(UiThumbnail.STAR_MARKED)
	assert_bool(_star().is_filled()).is_false()
	assert_array(_marks).is_empty()


func test_not_marked_its_star_shows_under_the_pointer() -> void:
	_thumbnail.can_be_marked = true
	assert_bool(_star().visible).is_false()

	_stage.point_at(_stage.centre_of(_thumbnail))

	assert_bool(_star().visible).is_true()


func test_a_press_on_its_star_marks_it() -> void:
	_thumbnail.can_be_marked = true
	_thumbnail.is_marked = true
	await get_tree().process_frame

	_stage.tap(_star())

	assert_array(_marks).is_equal([false])
	assert_bool(_thumbnail.is_marked).is_false()
	assert_array(_presses).is_empty()


func _star() -> UiIconButton:
	return _thumbnail.get_node("%Star")


func test_one_that_can_be_removed_has_a_bin_in_place_of_its_star() -> void:
	_thumbnail.can_be_marked = true
	_thumbnail.is_marked = true
	assert_bool(_bin().visible).is_false()

	_thumbnail.can_be_removed = true

	assert_bool(_bin().visible).is_true()
	assert_bool(_star().visible).is_false()


func test_a_press_on_its_bin_asks_to_remove_it_and_is_not_a_press_on_it() -> void:
	var removals: Array[bool] = []
	_thumbnail.removed.connect(func() -> void: removals.append(true))
	_thumbnail.can_be_removed = true
	await get_tree().process_frame

	_stage.tap(_bin())

	assert_array(removals).is_equal([true])
	assert_array(_presses).is_empty()


func _bin() -> UiIconButton:
	return _thumbnail.get_node("%Bin")


func test_with_a_note_it_is_a_card_with_its_name_and_its_note_at_the_left() -> void:
	var title: Label = _thumbnail.get_node("%Title")
	var note: Label = _thumbnail.get_node("%Note")
	_thumbnail.title = "Moon harbour"
	assert_bool(note.visible).is_false()
	assert_int(title.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_CENTER)

	_thumbnail.note = "Comes with the game"

	assert_bool(note.visible).is_true()
	assert_str(note.text).is_equal("Comes with the game")
	assert_int(title.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_LEFT)
