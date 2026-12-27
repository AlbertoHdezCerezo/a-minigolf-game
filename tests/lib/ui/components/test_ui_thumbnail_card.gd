extends GdUnitTestSuite
## UiThumbnail as a card: its name and note, its buttons to copy and delete, its mark of
## changes not kept, and its ring round its picture. ARC-21.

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


func test_a_card_can_have_a_button_to_copy_and_one_to_delete() -> void:
	var copy: UiIconButton = _thumbnail.get_node("%Copy")
	var delete: UiIconButton = _thumbnail.get_node("%Delete")
	assert_bool(copy.visible).is_false()
	assert_bool(delete.visible).is_false()

	_thumbnail.can_be_copied = true
	_thumbnail.can_be_deleted = true

	assert_bool(copy.is_visible_in_tree()).is_true()
	assert_bool(delete.is_visible_in_tree()).is_true()


func test_a_press_on_its_buttons_asks_for_a_copy_and_for_a_delete() -> void:
	_thumbnail.can_be_copied = true
	_thumbnail.can_be_deleted = true
	var asked: Array[String] = []
	_thumbnail.copy_requested.connect(func() -> void: asked.append("copy"))
	_thumbnail.delete_requested.connect(func() -> void: asked.append("delete"))

	(_thumbnail.get_node("%Copy") as UiIconButton).pressed.emit()
	(_thumbnail.get_node("%Delete") as UiIconButton).pressed.emit()

	assert_array(asked).is_equal(["copy", "delete"])


func test_one_with_changes_not_kept_has_a_dot_before_its_name() -> void:
	var dot: Control = _thumbnail.get_node("%ChangedDot")
	_thumbnail.title = "Moon harbour"
	assert_bool(dot.visible).is_false()

	_thumbnail.is_changed = true

	assert_bool(dot.is_visible_in_tree()).is_true()


func test_a_card_has_its_name_as_the_words_of_the_ui_over_a_quieter_note() -> void:
	var title: Label = _thumbnail.get_node("%Title")
	_thumbnail.title = "Moon harbour"
	assert_str(title.theme_type_variation).is_equal(UiThemeConfig.CAPTION)

	_thumbnail.note = "Comes with the game"

	assert_str(title.theme_type_variation).is_equal(UiThemeConfig.BODY)
	assert_str((_thumbnail.get_node("%Note") as Label).theme_type_variation).is_equal(
		UiThemeConfig.CAPTION
	)


func test_a_picked_card_has_its_ring_round_its_picture_and_none_round_its_box() -> void:
	_thumbnail.note = "Comes with the game"
	assert_float(_thumbnail.get_ring_color().a).is_equal(0.0)

	_thumbnail.is_picked = true
	await get_tree().process_frame

	assert_object(_thumbnail.get_ring_color()).is_equal(_stage.scheme.ink)
	assert_float(_stage.border_of(_thumbnail).a).is_equal(0.0)


func test_a_card_with_changes_not_kept_has_its_ring_in_the_accent() -> void:
	_thumbnail.note = "Not saved"

	_thumbnail.is_changed = true

	assert_object(_thumbnail.get_ring_color()).is_equal(_stage.scheme.accent)
