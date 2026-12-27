extends GdUnitTestSuite
## UiBlankSlate: what stands where there is nothing to show. Each of its parts shows only
## when it is given, and a press on its button is said. ARC-21.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const BLANK_SLATE: PackedScene = preload("res://lib/ui/components/ui_blank_slate.tscn")
const STAR: Texture2D = preload("res://lib/ui/components/icons/star.svg")

var _stage: UiStage
var _slate: UiBlankSlate


func before_test() -> void:
	_stage = UiStage.new(self)
	_slate = BLANK_SLATE.instantiate()
	_stage.add(_slate, Vector2(40.0, 40.0))


func _part(part_name: String) -> Control:
	return _slate.get_node("%" + part_name)


func test_given_nothing_it_shows_nothing() -> void:
	for part_name: String in ["Icon", "Title", "Note", "Action"]:
		assert_bool(_part(part_name).visible).is_false()


func test_it_shows_its_title_and_its_note() -> void:
	_slate.title = "No tile picked"
	_slate.note = "Pick a tile to place it"

	assert_bool(_part("Title").visible).is_true()
	assert_str((_part("Title") as Label).text).is_equal("No tile picked")
	assert_str((_part("Note") as Label).text).is_equal("Pick a tile to place it")


func test_it_shows_its_icon() -> void:
	_slate.icon = STAR

	assert_bool(_part("Icon").visible).is_true()
	assert_object((_part("Icon") as UiIcon).picture).is_same(STAR)


func test_it_has_a_button_once_it_has_words_for_it() -> void:
	_slate.action_label = "Show all"

	assert_bool(_part("Action").visible).is_true()
	assert_str((_part("Action") as UiButton).text).is_equal("Show all")


func test_a_press_on_its_button_is_said() -> void:
	var presses: Array[bool] = []
	_slate.action_pressed.connect(func() -> void: presses.append(true))
	_slate.action_label = "Show all"
	await get_tree().process_frame
	await get_tree().process_frame

	_stage.tap(_part("Action"))

	assert_int(presses.size()).is_equal(1)
